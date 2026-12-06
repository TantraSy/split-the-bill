import 'package:flutter/foundation.dart';

/// Batas jumlah menu untuk paket Gratis.
///
/// Yang dihitung adalah baris menu, bukan kuantitas. Satu baris struk
/// berapa pun qty-nya tetap dihitung satu menu. Satu porsi manual yang
/// dibagi ke beberapa orang juga tetap dihitung satu menu.
const int freeMenuLimit = 8;

enum Plan { free, monthly, yearly, lifetime }

extension PlanInfo on Plan {
  bool get isPaid => this != Plan.free;

  String get label => switch (this) {
        Plan.free => 'Gratis',
        Plan.monthly => 'Bulanan',
        Plan.yearly => 'Tahunan',
        Plan.lifetime => 'Lifetime',
      };

  int get price => switch (this) {
        Plan.free => 0,
        Plan.monthly => 5000,
        Plan.yearly => 13000,
        Plan.lifetime => 18000,
      };

  String get periodLabel => switch (this) {
        Plan.free => '',
        Plan.monthly => '/ bulan',
        Plan.yearly => '/ tahun',
        Plan.lifetime => 'sekali bayar',
      };

  String get description => switch (this) {
        Plan.free => 'Fitur dasar dengan batas menu.',
        Plan.monthly => 'Coba dulu, perpanjang otomatis.',
        Plan.yearly => 'Lebih hemat untuk pemakaian rutin.',
        Plan.lifetime => 'Sekali bayar, akses selamanya.',
      };
}

/// Mengizinkan aktivasi Premium lokal (simulasi pembelian) tanpa Play Billing.
///
/// Aktif otomatis di build debug. Untuk build demo/tugas, aktifkan juga di
/// release dengan `--dart-define=ALLOW_LOCAL_PREMIUM=true` supaya kondisi
/// berbayar tetap bisa diperagakan tanpa transaksi nyata.
const bool allowLocalPremium =
    kDebugMode || bool.fromEnvironment('ALLOW_LOCAL_PREMIUM');

bool isOverFreeMenuLimit(int menuCount, {required bool premium}) =>
    !premium && menuCount > freeMenuLimit;

bool canAddMenuItem(int menuCount, {required bool premium}) =>
    premium || menuCount < freeMenuLimit;

String receiptLimitMessage(int menuCount) =>
    'Struk ini berisi $menuCount item, paket Gratis maksimal $freeMenuLimit item. '
    'Hapus item atau buka Premium.';

String manualLimitMessage() =>
    'Paket Gratis maksimal menginput $freeMenuLimit menu.';

/// Sumber kebenaran status Premium di aplikasi.
///
/// Pada Phase A status masih lokal dan hanya bisa diaktifkan di debug.
/// Nanti RevenueCat akan mengisi [plan] dan [expiresAt] dari entitlement
/// yang terikat ke akun Firebase, sehingga status ikut pindah perangkat.
class PremiumController extends ChangeNotifier {
  Plan _plan = Plan.free;
  DateTime? _expiresAt;

  Plan get plan => _plan;
  DateTime? get expiresAt => _expiresAt;

  /// True setelah RevenueCat/Play Billing tersambung.
  bool get storeReady => false;

  bool get isPremium {
    if (_plan == Plan.free) return false;
    if (_plan == Plan.lifetime) return true;
    final until = _expiresAt;
    return until == null || until.isAfter(DateTime.now());
  }

  int? get daysLeft {
    final until = _expiresAt;
    if (until == null) return null;
    final d = until.difference(DateTime.now()).inDays;
    return d < 0 ? 0 : d;
  }

  String get statusLabel => isPremium ? _plan.label : 'Gratis';

  /// Aktivasi lokal untuk pengujian. Tidak dipakai di build release.
  void debugSetPlan(Plan plan) {
    _plan = plan;
    _expiresAt = switch (plan) {
      Plan.monthly => DateTime.now().add(const Duration(days: 30)),
      Plan.yearly => DateTime.now().add(const Duration(days: 365)),
      _ => null,
    };
    notifyListeners();
  }

  /// Phase A: pembelian asli belum ada. Di debug kita aktifkan lokal agar
  /// seluruh gating bisa diuji. Phase C akan mengganti isi method ini dengan
  /// RevenueCat `purchasePackage`.
  Future<bool> purchase(Plan plan) async {
    if (!allowLocalPremium || plan == Plan.free) return false;
    debugSetPlan(plan);
    return true;
  }

  /// Phase C: RevenueCat `restorePurchases`. Untuk sekarang tidak ada
  /// pembelian asli yang bisa dipulihkan.
  Future<bool> restore() async => isPremium;

  void reset() {
    _plan = Plan.free;
    _expiresAt = null;
    notifyListeners();
  }
}

final premium = PremiumController();
