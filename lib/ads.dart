import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'premium.dart';
import 'theme.dart';

// Unit test resmi Google. Ganti dengan unit produksi setelah akun AdMob siap.
const _testInterstitialUnitId = 'ca-app-pub-3940256099942544/1033173712';

/// Mengatur frekuensi iklan. Satu tagihan hanya menampilkan satu interstitial.
class AdController extends ChangeNotifier {
  final Set<String> _shown = {};
  InterstitialAd? _interstitial;
  bool _loading = false;
  bool _initialized = false;
  bool _ready = false;
  String? _lastError;

  /// True setelah SDK AdMob berhasil diinisialisasi di perangkat.
  /// Di widget test nilainya tetap false, jadi placeholder yang dipakai.
  bool get isReady => _ready;

  /// True kalau ada interstitial yang sudah selesai dimuat.
  bool get hasAd => _interstitial != null;

  /// Pesan error terakhir dari AdMob, untuk diagnosis di build debug.
  String? get lastError => _lastError;

  bool shouldShow(String billId, {bool? premiumUser}) {
    final isPremium = premiumUser ?? premium.isPremium;
    if (isPremium) return false;
    return !_shown.contains(billId);
  }

  void markShown(String billId) {
    if (_shown.add(billId)) notifyListeners();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      _ready = true;
      _lastError = null;
      unawaited(preload());
    } catch (e) {
      _lastError = 'Inisialisasi: $e';
      debugPrint('AdMob gagal diinisialisasi: $e');
    }
  }

  /// Siapkan satu interstitial di latar belakang.
  Future<void> preload() async {
    if (premium.isPremium || _interstitial != null || _loading) return;
    _loading = true;

    final done = Completer<void>();
    try {
      await InterstitialAd.load(
        adUnitId: _testInterstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitial = ad;
            _loading = false;
            _lastError = null;
            debugPrint('Interstitial siap dimuat.');
            if (!done.isCompleted) done.complete();
          },
          onAdFailedToLoad: (error) {
            _loading = false;
            _lastError = 'Muat: ${error.code} — ${error.message}';
            debugPrint('Interstitial gagal dimuat: $error');
            if (!done.isCompleted) done.complete();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      _lastError = 'Muat: $e';
      debugPrint('Interstitial gagal dimuat: $e');
      if (!done.isCompleted) done.complete();
    }

    // Jangan menahan alur kalau jaringan lambat.
    await done.future.timeout(const Duration(seconds: 4), onTimeout: () {});
  }

  /// Tampilkan iklan dan tunggu sampai pengguna menutupnya.
  ///
  /// Mengembalikan `true` kalau iklan benar-benar tampil.
  Future<bool> showInterstitial() async {
    if (premium.isPremium) return false;
    if (_interstitial == null) {
      await preload();
    }

    final ad = _interstitial;
    if (ad == null) {
      unawaited(preload());
      return false;
    }
    _interstitial = null;

    final closed = Completer<void>();
    var failed = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
        unawaited(preload());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        failed = true;
        _lastError = 'Tampil: ${error.code} — ${error.message}';
        debugPrint('Interstitial gagal tampil: $error');
        ad.dispose();
        if (!closed.isCompleted) closed.complete();
        unawaited(preload());
      },
    );

    try {
      await ad.show();
    } catch (e) {
      failed = true;
      _lastError = 'Tampil: $e';
      debugPrint('Interstitial gagal tampil: $e');
      ad.dispose();
      if (!closed.isCompleted) closed.complete();
      unawaited(preload());
    }

    await closed.future.timeout(const Duration(minutes: 2), onTimeout: () {});
    return !failed;
  }

  void reset() {
    _shown.clear();
    notifyListeners();
  }
}

final ads = AdController();

/// Inisialisasi AdMob. Hanya berjalan di Android.
Future<void> initializeAds() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await ads.initialize();
  } catch (e) {
    debugPrint('AdMob gagal diinisialisasi: $e');
  }
}

/// Tampilkan interstitial untuk pengguna Gratis, maksimal sekali per tagihan.
/// Kalau iklan gagal dimuat, alur tetap lanjut ke halaman Hasil.
Future<void> showBillInterstitial(
  BuildContext context, {
  required String billId,
}) async {
  if (!ads.shouldShow(billId)) return;

  // Tandai lebih dulu supaya tap ganda tidak memunculkan dua iklan.
  ads.markShown(billId);

  // Widget test dan desktop memakai placeholder supaya tidak butuh SDK iklan.
  if (defaultTargetPlatform != TargetPlatform.android || !ads.isReady) {
    if (!kDebugMode) return;
    await _showPlaceholder(
      context,
      reason: ads.isReady ? null : 'SDK AdMob belum siap.',
    );
    return;
  }

  final shown = await ads.showInterstitial();
  if (shown) return;

  // Di build debug, tampilkan penyebabnya supaya mudah didiagnosis.
  if (!kDebugMode || !context.mounted) return;
  await _showPlaceholder(context, reason: ads.lastError);
}

Future<void> _showPlaceholder(BuildContext context, {String? reason}) {
  final detail = reason == null ? '' : '\n\nPenyebab (debug):\n$reason';
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.surface,
      title: const Row(children: [
        Icon(Icons.campaign_outlined, color: C.amber),
        SizedBox(width: 10),
        Text('Iklan'),
      ]),
      content: Text(
        'Slot iklan interstitial (placeholder).\n\n'
        'Di perangkat Android, iklan test AdMob akan tampil di sini. '
        'Pengguna Premium tidak melihat iklan.$detail',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Lanjut'),
        ),
      ],
    ),
  );
}
