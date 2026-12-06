import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AppUser {
  final String id, name, email;
  final String? photoUrl;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.photoUrl,
  });
}

/// Login Google lewat Firebase Auth.
///
/// Semua data akun disimpan di Firebase, jadi akun yang sama bisa dipakai
/// untuk memulihkan Premium dan menyinkronkan riwayat di perangkat lain.
class AuthController extends ChangeNotifier {
  AppUser? _user;
  StreamSubscription<User?>? _sub;
  bool _configured = false;

  AppUser? get user => _user;
  bool get isSignedIn => _user != null;

  /// True setelah Firebase Auth berhasil diinisialisasi.
  bool get isConfigured => _configured;

  Future<void> init() async {
    if (_configured) return;
    _configured = true;
    _apply(FirebaseAuth.instance.currentUser);
    _sub = FirebaseAuth.instance.authStateChanges().listen(_apply);
  }

  void _apply(User? user) {
    if (user == null) {
      _user = null;
    } else {
      final displayName = user.displayName?.trim();
      final email = user.email ?? '';
      _user = AppUser(
        id: user.uid,
        name: displayName != null && displayName.isNotEmpty
            ? displayName
            : (email.contains('@') ? email.split('@').first : 'Pengguna'),
        email: email,
        photoUrl: user.photoURL,
      );
    }
    notifyListeners();
  }

  Future<String?> signInWithGoogle() async {
    if (!_configured) {
      return 'Login Google belum siap. Coba buka ulang aplikasi.';
    }
    try {
      final google = GoogleSignIn();
      // Pastikan pemilih akun muncul lagi walau sebelumnya sudah pernah login.
      try {
        await google.signOut();
      } catch (_) {}
      final account = await google.signIn();
      if (account == null) return 'Login dibatalkan.';

      final authentication = await account.authentication;
      if (authentication.idToken == null) {
        return 'Google tidak mengembalikan token login. Coba lagi.';
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: authentication.accessToken,
        idToken: authentication.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      return null;
    } on PlatformException catch (e) {
      return _googleMessage(e);
    } on FirebaseAuthException catch (e) {
      return _authMessage(e);
    } catch (e) {
      return 'Login Google gagal: $e';
    }
  }

  String _googleMessage(PlatformException e) {
    switch (e.code) {
      case 'sign_in_canceled':
        return 'Login dibatalkan.';
      case 'network_error':
        return 'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.';
      case 'sign_in_failed':
        return 'Google Sign-In gagal. Pastikan package name dan SHA-1 di '
            'Firebase sudah cocok dengan aplikasi yang terpasang.';
      default:
        return e.message ?? 'Google Sign-In gagal (${e.code}).';
    }
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'web-context-canceled':
      case 'cancelled':
      case 'user-cancelled':
        return 'Login dibatalkan.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.';
      case 'operation-not-allowed':
        return 'Login Google belum diaktifkan di Firebase Console.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan metode login lain.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      default:
        return e.message ?? 'Login Google gagal (${e.code}).';
    }
  }

  Future<void> signOut() async {
    if (_configured) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      await FirebaseAuth.instance.signOut();
    }
    _user = null;
    notifyListeners();
  }

  Future<String?> deleteAccount() async {
    if (!_configured) return 'Login belum aktif.';
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Belum ada akun yang login.';
    try {
      await _deleteCloudData(user.uid);
      try {
        await GoogleSignIn().disconnect();
      } catch (_) {}
      await user.delete();
      _user = null;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return 'Sesi login sudah terlalu lama. Logout, login ulang, lalu coba '
            'hapus akun lagi.';
      }
      return e.message ?? 'Gagal menghapus akun.';
    } catch (e) {
      return 'Gagal menghapus akun: $e';
    }
  }

  Future<void> _deleteCloudData(String uid) async {
    for (final name in ['history', 'deleted']) {
      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(name);
      while (true) {
        final snap = await col.limit(400).get();
        if (snap.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        if (snap.docs.length < 400) break;
      }
    }
  }

  /// Hanya untuk menguji tampilan profil di debug.
  void debugSignIn() {
    _user = const AppUser(
      id: 'dev',
      name: 'Pengguna Dev',
      email: 'dev@patungan.local',
    );
    notifyListeners();
  }

  void debugSignOut() {
    _user = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final auth = AuthController();
