import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'auth.dart';
import 'controller.dart';
import 'history_prefs.dart';
import 'models.dart';

/// Riwayat lokal + cadangan Firestore.
///
/// Struktur cloud:
/// - `users/{uid}/history/{historyId}` — entri riwayat.
/// - `users/{uid}/deleted/{historyId}` — penanda bahwa entri sudah dihapus,
///   supaya tidak muncul lagi saat sinkronisasi berikutnya.
class CloudHistory {
  /// UID yang riwayat lokalnya sudah digabung dengan cloud pada sesi ini.
  /// Sebelum penggabungan selesai, cloud tidak boleh dihapus massal karena
  /// lokal belum tentu memuat semua entri.
  String? _syncedUid;
  Future<int>? _syncing;

  CollectionReference<Map<String, dynamic>> _history(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('history');

  CollectionReference<Map<String, dynamic>> _deleted(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('deleted');

  /// Dipanggil saat logout supaya sesi berikutnya melakukan penggabungan ulang.
  void resetSyncState() {
    _syncedUid = null;
  }

  /// Ambil riwayat cloud, gabungkan dengan lokal, lalu simpan hasilnya.
  ///
  /// Kalau id sama, data lokal dipertahankan karena perangkat ini yang sedang
  /// dipakai. Entri yang hanya ada di cloud akan ditambahkan ke lokal. Entri
  /// yang punya penanda hapus tidak pernah dikembalikan.
  Future<int> syncNow() {
    final uid = auth.user?.id;
    if (uid == null) return Future.value(0);
    final running = _syncing;
    if (running != null) return running;
    final future = _doSync(uid);
    _syncing = future.whenComplete(() => _syncing = null);
    return _syncing!;
  }

  Future<int> _doSync(String uid) async {
    _syncedUid = null;

    final cloud = await _downloadHistory(uid);
    final deletedIds = await _downloadDeleted(uid);

    final merged = <String, HistoryEntry>{
      for (final entry in bill.history)
        if (!deletedIds.contains(entry.id)) entry.id: entry,
    };
    for (final entry in cloud) {
      if (deletedIds.contains(entry.id)) continue;
      merged.putIfAbsent(entry.id, () => entry);
    }

    final list = merged.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final capped = list.take(100).toList();
    bill.loadHistory(capped);
    await saveHistoryPrefs(capped);
    await _syncCloud(uid, capped, removeMissing: true);
    _syncedUid = uid;
    return capped.length;
  }

  /// Dipanggil setiap riwayat lokal berubah. Kegagalan cloud tidak boleh
  /// mengganggu penyimpanan lokal.
  Future<void> saveCurrent(List<HistoryEntry> list) async {
    // Tunggu penggabungan awal selesai supaya penghapusan tidak salah sasaran.
    final pending = _syncing;
    if (pending != null) {
      try {
        await pending;
      } catch (e) {
        debugPrint('Sinkronisasi riwayat gagal: $e');
      }
    }

    final uid = auth.user?.id;
    if (uid == null) return;
    final synced = _syncedUid == uid;
    if (list.isEmpty && !synced) return;

    try {
      await _syncCloud(uid, list, removeMissing: synced);
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat ke Firestore: $e');
    }
  }

  Future<List<HistoryEntry>> _downloadHistory(String uid) async {
    final snap = await _history(uid).get();
    final list = <HistoryEntry>[];
    for (final doc in snap.docs) {
      try {
        final data = <String, dynamic>{...doc.data(), 'id': doc.id};
        list.add(HistoryEntry.fromJson(data));
      } catch (e) {
        debugPrint('Riwayat cloud tidak valid (${doc.id}): $e');
      }
    }
    return list;
  }

  Future<Set<String>> _downloadDeleted(String uid) async {
    final snap = await _deleted(uid).get();
    return {for (final doc in snap.docs) doc.id};
  }

  /// Hapus semua data cloud lalu unggah riwayat dari perangkat ini.
  /// Dipakai untuk membersihkan sisa data lama yang tidak bisa dilacak lagi.
  Future<int> replaceCloudWithLocal() async {
    final uid = auth.user?.id;
    if (uid == null) return 0;
    await _deleteCollection(_history(uid));
    await _deleteCollection(_deleted(uid));
    _syncedUid = uid;
    final local = bill.history.take(100).toList();
    await _syncCloud(uid, local, removeMissing: false);
    return local.length;
  }

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> col,
  ) async {
    while (true) {
      final snap = await col.limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (snap.docs.length < 400) return;
    }
  }

  /// Unggah entri lokal. Kalau [removeMissing] true, dokumen cloud yang sudah
  /// tidak ada di lokal ikut dihapus dan diberi penanda hapus.
  Future<void> _syncCloud(
    String uid,
    List<HistoryEntry> list, {
    required bool removeMissing,
  }) async {
    final entries = list.take(100).toList();
    final ids = {for (final entry in entries) entry.id};
    final history = _history(uid);
    final deleted = _deleted(uid);

    var batch = FirebaseFirestore.instance.batch();
    var ops = 0;

    Future<void> flush() async {
      if (ops == 0) return;
      await batch.commit();
      batch = FirebaseFirestore.instance.batch();
      ops = 0;
    }

    for (final entry in entries) {
      batch.set(
        history.doc(entry.id),
        {
          ...entry.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      // Urungkan hapus: entri yang kembali ada tidak boleh punya penanda hapus.
      batch.delete(deleted.doc(entry.id));
      ops += 2;
      if (ops >= 400) await flush();
    }
    await flush();

    if (!removeMissing) return;

    final remote = await history.get();
    for (final doc in remote.docs) {
      if (ids.contains(doc.id)) continue;
      batch.delete(doc.reference);
      batch.set(deleted.doc(doc.id), {
        'deletedAt': FieldValue.serverTimestamp(),
      });
      ops += 2;
      if (ops >= 400) await flush();
    }
    await flush();
  }
}

final cloudHistory = CloudHistory();
