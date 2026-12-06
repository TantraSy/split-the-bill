import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ads.dart';
import 'auth.dart';
import 'cloud_history.dart';
import 'controller.dart';
import 'draft_store.dart';
import 'history_prefs.dart';
import 'home.dart';
import 'scan_flow.dart';
import 'splash.dart';
import 'theme.dart';

String? _syncedUid;

Future<void> _syncAfterLogin() async {
  try {
    await cloudHistory.syncNow();
  } catch (e) {
    debugPrint('Sinkronisasi riwayat gagal: $e');
  }
}

void _onAuthChanged() {
  final uid = auth.user?.id;
  if (uid == null) {
    _syncedUid = null;
    cloudHistory.resetSyncState();
    return;
  }
  if (uid == _syncedUid) return;
  _syncedUid = uid;
  unawaited(_syncAfterLogin());
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
  );

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase belum siap: $e');
  }

  // Iklan AdMob: siapkan interstitial test di latar belakang.
  unawaited(initializeAds());

  // Scan struk: kamera atau galeri, lalu OCR (lihat scan_flow.dart).
  bill.onScanReceipt = scanReceipt;

  // Riwayat tersimpan permanen (shared_preferences) + cadangan Firestore.
  bill.loadHistory(await loadHistoryPrefs());
  bill.onHistoryChanged = (list) {
    saveHistoryPrefs(list);
    unawaited(cloudHistory.saveCurrent(list));
  };

  if (firebaseReady) {
    auth.addListener(_onAuthChanged);
    await auth.init();
  }

  // Draft patungan yang belum selesai, dipulihkan saat aplikasi dibuka.
  final draft = await loadDraftPrefs();
  if (draft != null) bill.loadDraft(draft);
  Timer? draftTimer;
  bill.onDraftChanged = (data) {
    draftTimer?.cancel();
    draftTimer = Timer(
      const Duration(milliseconds: 400),
      () => saveDraftPrefs(data),
    );
  };

  runApp(const SplitTheBillApp());
}

class SplitTheBillApp extends StatelessWidget {
  const SplitTheBillApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Split The Bill',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const SplashScreen(next: AppShell()),
      );
}
