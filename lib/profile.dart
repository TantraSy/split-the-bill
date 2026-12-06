import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'ads.dart';
import 'auth.dart';
import 'cloud_history.dart';
import 'models.dart';
import 'paywall.dart';
import 'premium.dart';
import 'theme.dart';
import 'widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _signIn(BuildContext context) async {
    if (!auth.isConfigured) {
      final simulate = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Login belum aktif'),
          content: const Text(
            'Firebase Auth dan Google Sign-In akan disambungkan pada tahap '
            'berikutnya. Setelah aktif, akun yang sama bisa dipakai untuk '
            'memulihkan Premium dan menyinkronkan riwayat di perangkat lain.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tutup'),
            ),
            if (kDebugMode)
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Simulasi login'),
              ),
          ],
        ),
      );
      if (simulate == true) auth.debugSignIn();
      return;
    }
    final error = await auth.signInWithGoogle();
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await auth.signOut();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          const SnackBar(content: Text('Berhasil keluar dari akun.')));
  }

  Future<void> _deleteAccount(BuildContext context) async {
    if (!auth.isSignedIn) {
      _info(context, 'Hapus akun',
          'Belum ada akun yang login. Login dulu untuk menghapus akun.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: const Text(
          'Akun, data langganan, dan seluruh riwayat yang tersimpan di cloud '
          'akan dihapus permanen. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await auth.deleteAccount();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(error ?? 'Akun berhasil dihapus.'),
      ));
  }

  Future<void> _syncHistory(BuildContext context) async {
    if (!auth.isSignedIn) {
      _info(
        context,
        'Sinkronisasi riwayat',
        'Login dulu untuk mencadangkan riwayat ke akun dan membukanya di '
            'perangkat lain.',
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Menyinkronkan riwayat...')));
    try {
      final count = await cloudHistory.syncNow();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Riwayat tersinkron: $count entri.'),
        ));
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Gagal sinkronisasi riwayat: $e'),
        ));
    }
  }

  Future<void> _restorePremium(BuildContext context) async {
    final ok = await premium.restore();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(ok
            ? 'Premium sudah aktif di akun ini.'
            : 'Belum ada pembelian yang bisa dipulihkan. Pembelian asli aktif '
                'setelah RevenueCat tersambung.'),
      ));
  }

  void _info(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetCloud(BuildContext context) async {
    if (!auth.isSignedIn) {
      _info(
        context,
        'Reset cloud',
        'Login dulu untuk menyamakan data cloud dengan riwayat di HP ini.',
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset cloud'),
        content: const Text(
          'Semua riwayat di cloud akan dihapus, lalu diunggah ulang dari HP '
          'ini. Riwayat di HP tidak berubah.\n\n'
          'Gunakan setelah menghapus entri yang masih muncul kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Menyamakan cloud dengan HP ini...')),
      );
    try {
      final count = await cloudHistory.replaceCloudWithLocal();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Cloud diperbarui: $count entri.')),
        );
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal reset cloud: $e')));
    }
  }

  void _adStatus(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final detail = [
      'SDK AdMob siap: ${ads.isReady ? "ya" : "belum"}',
      'Iklan sudah termuat: ${ads.hasAd ? "ya" : "belum"}',
      'Unit: interstitial test Google',
      'Error terakhir: ${ads.lastError ?? "tidak ada"}',
    ].join('\n');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Status iklan'),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ads.preload();
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Memuat ulang iklan...')),
                );
            },
            child: const Text('Muat ulang'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([auth, premium]),
      builder: (context, _) {
        final user = auth.user;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            const Text(
              'Profil',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Akun, paket, dan pengaturan aplikasi.',
              style: TextStyle(color: C.muted),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Row(children: [
                if (user == null)
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: a(C.primary, .16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: C.primarySoft,
                      size: 26,
                    ),
                  )
                else
                  Avatar(user.name, size: 52, strong: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Belum login',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user?.email ??
                            'Login untuk mengikat Premium dan mencadangkan riwayat.',
                        maxLines: 2,
                        style: const TextStyle(
                          color: C.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (user == null)
                  SoftButton(
                    'Masuk',
                    icon: Icons.login_rounded,
                    onTap: () => _signIn(context),
                  )
                else
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: () => _signOut(context),
                    icon: const Icon(Icons.logout_rounded, color: C.muted),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            _PremiumCard(
              onUpgrade: () => openPaywall(
                context,
                reason: 'Aktifkan Premium untuk menu tanpa batas, bebas iklan, '
                    'dan bagikan hasil patungan.',
              ),
              onManage: () => _info(
                context,
                'Kelola langganan',
                'Pengelolaan langganan akan tersedia setelah Google Play '
                    'Billing dan RevenueCat tersambung. Setelah itu, pembayaran '
                    'bisa dikelola dari Google Play.',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Pengaturan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _MenuRow(
                  icon: Icons.cloud_sync_outlined,
                  title: 'Sinkronisasi riwayat',
                  subtitle: user == null
                      ? 'Login untuk mencadangkan riwayat ke akun.'
                      : 'Cadangkan dan pulihkan riwayat lewat akun ini.',
                  trailing: Pill(
                    user == null ? 'Login' : 'Aktif',
                    color: user == null ? C.amber : C.lime,
                  ),
                  onTap: () => _syncHistory(context),
                ),
                const Divider(color: C.line, height: 1),
                _MenuRow(
                  icon: Icons.restore_rounded,
                  title: 'Pulihkan pembelian',
                  subtitle: 'Pakai akun yang sama dengan saat membeli.',
                  onTap: () => _restorePremium(context),
                ),
                const Divider(color: C.line, height: 1),
                _MenuRow(
                  icon: Icons.shield_outlined,
                  title: 'Kebijakan privasi',
                  subtitle: 'Data apa yang disimpan dan bagaimana.',
                  onTap: () => _info(
                    context,
                    'Kebijakan privasi',
                    'Tautan kebijakan privasi akan ditambahkan sebelum rilis. '
                        'Aplikasi menyimpan nama peserta, menu, dan nominal '
                        'tagihan untuk keperluan perhitungan dan riwayat.',
                  ),
                ),
                const Divider(color: C.line, height: 1),
                _MenuRow(
                  icon: Icons.description_outlined,
                  title: 'Syarat & ketentuan',
                  subtitle: 'Aturan penggunaan aplikasi dan langganan.',
                  onTap: () => _info(
                    context,
                    'Syarat & ketentuan',
                    'Tautan syarat dan ketentuan akan ditambahkan sebelum '
                        'rilis, termasuk ketentuan langganan bulanan, tahunan, '
                        'dan lifetime.',
                  ),
                ),
                const Divider(color: C.line, height: 1),
                _MenuRow(
                  icon: Icons.delete_outline_rounded,
                  title: 'Hapus akun',
                  subtitle: 'Hapus akun dan seluruh data cloud.',
                  color: C.danger,
                  onTap: () => _deleteAccount(context),
                ),
              ]),
            ),
            if (allowLocalPremium) ...[
              const SizedBox(height: 20),
              const Row(children: [
                Text(
                  'Mode pengembangan',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                Spacer(),
                Pill('DEV', color: C.amber),
              ]),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: const Text('Premium (dev)'),
                    subtitle: const Text(
                      'Menguji batas 8 menu, iklan, dan share. Hanya untuk demo.',
                    ),
                    value: premium.isPremium,
                    onChanged: (v) {
                      if (v) {
                        premium.debugSetPlan(Plan.lifetime);
                      } else {
                        premium.reset();
                      }
                    },
                  ),
                  const Divider(color: C.line, height: 1),
                  _MenuRow(
                    icon: Icons.campaign_outlined,
                    title: 'Reset iklan per tagihan',
                    subtitle: 'Iklan placeholder muncul lagi di tagihan ini.',
                    onTap: () {
                      ads.reset();
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(const SnackBar(
                          content: Text('Frekuensi iklan direset.'),
                        ));
                    },
                  ),
                  const Divider(color: C.line, height: 1),
                  _MenuRow(
                    icon: Icons.bug_report_outlined,
                    title: 'Status iklan',
                    subtitle: 'Lihat kesiapan SDK dan error AdMob terakhir.',
                    onTap: () => _adStatus(context),
                  ),
                  const Divider(color: C.line, height: 1),
                  _MenuRow(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Reset cloud = riwayat HP ini',
                    subtitle: 'Hapus riwayat cloud lalu unggah ulang dari HP.',
                    onTap: () => _resetCloud(context),
                  ),
                  if (!auth.isConfigured) ...[
                    const Divider(color: C.line, height: 1),
                    _MenuRow(
                      icon: auth.isSignedIn
                          ? Icons.person_off_outlined
                          : Icons.person_add_alt_1_outlined,
                      title: auth.isSignedIn
                          ? 'Simulasi logout'
                          : 'Simulasi login',
                      subtitle: 'Menguji tampilan profil tanpa Firebase.',
                      onTap: () {
                        if (auth.isSignedIn) {
                          auth.debugSignOut();
                        } else {
                          auth.debugSignIn();
                        }
                      },
                    ),
                  ],
                ]),
              ),
            ],
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'Split The Bill · v1.0.0',
                style: TextStyle(color: C.muted, fontSize: 12),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PremiumCard extends StatelessWidget {
  const _PremiumCard({required this.onUpgrade, required this.onManage});

  final VoidCallback onUpgrade;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final active = premium.isPremium;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF365314), Color(0xFF4D7C0F)],
              )
            : C.gradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: a(active ? C.lime : C.primary, .28),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              active
                  ? Icons.workspace_premium_rounded
                  : Icons.lock_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                active ? 'Premium aktif' : 'Paket Gratis',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
            Pill(
              premium.statusLabel,
              color: Colors.white,
            ),
          ]),
          const SizedBox(height: 8),
          Text(
            active
                ? premium.plan == Plan.lifetime
                    ? 'Aktif selamanya. Semua fitur terbuka di semua perangkat.'
                    : 'Berlaku sampai ${premium.expiresAt == null ? '-' : tgl(premium.expiresAt!)}'
                        '${premium.daysLeft == null ? '' : ' · sisa ${premium.daysLeft} hari'}.'
                : 'Maksimal $freeMenuLimit menu per tagihan, ada iklan, dan '
                    'share hasil terkunci.',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Pressable(
            onTap: active ? onManage : onUpgrade,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  active ? 'Kelola langganan' : 'Buka Premium',
                  style: const TextStyle(
                    color: C.primaryDeep,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  active
                      ? Icons.settings_outlined
                      : Icons.arrow_forward_rounded,
                  size: 16,
                  color: C.primaryDeep,
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.color = C.text,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        scale: .99,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: a(color == C.text ? C.primary : color, .14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 20,
                color: color == C.text ? C.primarySoft : color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: color,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: C.muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: C.muted, size: 20),
          ]),
        ),
      );
}
