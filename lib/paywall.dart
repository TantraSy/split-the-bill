import 'package:flutter/material.dart';
import 'models.dart';
import 'premium.dart';
import 'theme.dart';
import 'widgets.dart';

Future<bool> openPaywall(BuildContext context, {String? reason}) async {
  final result = await Navigator.of(context).push<bool>(
    slideRoute<bool>(PaywallScreen(reason: reason)),
  );
  return result ?? premium.isPremium;
}

Future<void> showFreeLimitDialog(
  BuildContext context, {
  required String message,
}) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Batas paket Gratis'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Nanti'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Buka Premium'),
        ),
      ],
    ),
  );
  if (go == true && context.mounted) {
    await openPaywall(context, reason: message);
  }
}

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, this.reason});

  final String? reason;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  Plan _selected = Plan.yearly;
  bool _busy = false;

  Future<void> _buy() async {
    setState(() => _busy = true);
    final ok = await premium.purchase(_selected);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Paket ${_selected.label} aktif (mode pengembangan).'),
        ));
      Navigator.of(context).pop(true);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text(
          'Pembelian asli belum aktif. Hubungkan Google Play Billing dan '
          'RevenueCat terlebih dahulu.',
        ),
      ));
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final ok = await premium.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(ok
            ? 'Premium sudah aktif di akun ini.'
            : 'Belum ada pembelian yang bisa dipulihkan.'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: premium,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Split The Bill Premium')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: C.gradient,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: a(C.primary, .35),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(40),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Semua fitur, tanpa batas',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Menu tanpa batas, bebas iklan, dan bisa langsung '
                      'membagikan hasil patungan.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.reason != null) ...[
                const SizedBox(height: 16),
                AppCard(
                  border: a(C.amber, .45),
                  child: Row(children: [
                    const Icon(Icons.lock_outline_rounded,
                        color: C.amber, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.reason!,
                        style: const TextStyle(
                          color: C.muted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ]),
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                'Pilih paket',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _PlanTile(
                plan: Plan.monthly,
                selected: _selected == Plan.monthly,
                onTap: () => setState(() => _selected = Plan.monthly),
              ),
              _PlanTile(
                plan: Plan.yearly,
                selected: _selected == Plan.yearly,
                badge: 'Paling hemat',
                onTap: () => setState(() => _selected = Plan.yearly),
              ),
              _PlanTile(
                plan: Plan.lifetime,
                selected: _selected == Plan.lifetime,
                badge: 'Sekali bayar',
                onTap: () => setState(() => _selected = Plan.lifetime),
              ),
              const SizedBox(height: 8),
              const _Benefits(),
              const SizedBox(height: 20),
              PrimaryButton(
                _busy
                    ? 'Memproses...'
                    : premium.isPremium
                        ? 'Premium sudah aktif'
                        : 'Aktifkan ${_selected.label}',
                icon: Icons.workspace_premium_rounded,
                onPressed: _busy || premium.isPremium ? null : _buy,
              ),
              Center(
                child: TextAction(
                  'Pulihkan pembelian',
                  icon: Icons.restore_rounded,
                  color: C.muted,
                  onTap: _busy ? null : _restore,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                allowLocalPremium
                    ? 'Mode pengembangan: pembelian mengaktifkan Premium lokal '
                        'di perangkat ini. Pembelian asli akan memakai Google '
                        'Play Billing dan RevenueCat.'
                    : 'Pembelian akan aktif setelah produk Google Play dan '
                        'RevenueCat dikonfigurasi. Harga akhir mengikuti '
                        'Google Play.',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final Plan plan;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? a(C.primary, .16) : C.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? C.primary : C.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? C.primarySoft : C.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(
                        plan.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Pill(badge!, color: C.lime),
                    ],
                  ]),
                  const SizedBox(height: 3),
                  Text(
                    plan.description,
                    style: const TextStyle(color: C.muted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rp(plan.price),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  plan.periodLabel,
                  style: const TextStyle(color: C.muted, fontSize: 11),
                ),
              ],
            ),
          ]),
        ),
      );
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  static const _items = [
    (Icons.all_inclusive_rounded, 'Menu tanpa batas'),
    (Icons.block_rounded, 'Bebas iklan interstitial'),
    (Icons.ios_share_rounded, 'Bagikan & salin hasil'),
    (Icons.cloud_sync_outlined, 'Sinkron riwayat antar perangkat'),
  ];

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            for (final item in _items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: a(C.lime, .14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(item.$1, color: C.lime, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.$2,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                  ),
                ]),
              ),
          ],
        ),
      );
}
