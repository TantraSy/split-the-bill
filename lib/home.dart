import 'package:flutter/material.dart';
import 'controller.dart';
import 'history.dart';
import 'login_prompt.dart';
import 'models.dart';
import 'participants.dart';
import 'profile.dart';
import 'theme.dart';
import 'widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeShowLoginPrompt(context);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: _i, children: [
            HomeScreen(onSeeAll: () => setState(() => _i = 1)),
            const HistoryScreen(),
            const ProfileScreen(),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (i) => setState(() => _i = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda'),
            NavigationDestination(
                icon: Icon(Icons.history_rounded), label: 'Riwayat'),
            NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profil'),
          ],
        ),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSeeAll});
  final VoidCallback onSeeAll;

  Future<bool> _ask(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _open(BuildContext context) =>
      Navigator.of(context).push(slideRoute(const ParticipantsScreen()));

  Future<void> _create(BuildContext context) async {
    if (bill.hasDraft) {
      final ok = await _ask(
        context,
        title: 'Draft masih ada',
        message:
            'Mulai hitungan baru akan mengganti draft patungan yang belum selesai.',
        confirmLabel: 'Mulai baru',
      );
      if (!ok || !context.mounted) return;
    }
    bill.reset();
    if (context.mounted) _open(context);
  }

  Future<void> _discardDraft(BuildContext context) async {
    final ok = await _ask(
      context,
      title: 'Buang draft?',
      message: 'Semua peserta dan pesanan pada draft ini akan dihapus.',
      confirmLabel: 'Buang',
    );
    if (ok) bill.reset();
  }

  Future<void> _scan(BuildContext context) async {
    final fn = bill.onScanReceipt;
    if (fn == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Fitur scan struk belum disambungkan.')));
      return;
    }
    if (bill.hasDraft) {
      final ok = await _ask(
        context,
        title: 'Draft masih ada',
        message:
            'Scan struk baru akan mengganti draft patungan yang belum selesai.',
        confirmLabel: 'Scan baru',
      );
      if (!ok || !context.mounted) return;
    }
    final r = await fn(context);
    if (r == null || !context.mounted) return;
    bill.reset();
    bill.setReceipt(r);
    _open(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: bill,
      builder: (context, _) {
        final recent = bill.history.take(3).toList();
        return ListView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            children: [
              FadeSlideIn(
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, gradient: C.gradient),
                    child: const Icon(Icons.receipt_long_rounded,
                        size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  const Text('SPLIT THE BILL',
                      style: TextStyle(
                          color: C.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2)),
                ]),
              ),
              const SizedBox(height: 32),
              const FadeSlideIn(
                index: 1,
                child: Text('Apa pesanan\nkalian hari ini?',
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -.8)),
              ),
              const SizedBox(height: 12),
              const FadeSlideIn(
                index: 2,
                child: Text(
                    'Satu orang nalangin, sisanya tinggal transfer. Biar aku yang hitung.',
                    style:
                        TextStyle(fontSize: 15, color: C.muted, height: 1.45)),
              ),
              const SizedBox(height: 32),
              if (bill.hasDraft) ...[
                FadeSlideIn(
                  index: 3,
                  child: AppCard(
                    border: a(C.primary, .35),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.play_circle_outline_rounded,
                                color: C.primarySoft),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text('Lanjutkan patungan',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15)),
                            ),
                            Pill(bill.people.isEmpty
                                ? '${bill.receiptItems.length} menu'
                                : '${bill.people.length} orang'),
                          ]),
                          const SizedBox(height: 6),
                          Text(
                            bill.people.isEmpty
                                ? 'Menu struk sudah terbaca, tinggal dibagi ke peserta.'
                                : '${bill.people.length} peserta · ${rp(bill.subtotal)}',
                            style: const TextStyle(
                                color: C.muted, fontSize: 12.5, height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton('Lanjutkan',
                              icon: Icons.arrow_forward_rounded,
                              iconAfter: true,
                              onPressed: () => _open(context)),
                          Center(
                            child: TextAction('Buang draft',
                                icon: Icons.delete_outline_rounded,
                                color: C.danger,
                                onTap: () => _discardDraft(context)),
                          ),
                        ]),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              if (bill.hasDraft)
                FadeSlideIn(
                  index: 4,
                  child: Center(
                    child: TextAction('Mulai hitungan baru',
                        icon: Icons.add_rounded,
                        color: C.muted,
                        onTap: () => _create(context)),
                  ),
                )
              else
                FadeSlideIn(
                    index: 3,
                    child: PrimaryButton('Hitungan Manual',
                        icon: Icons.add_rounded,
                        onPressed: () => _create(context))),
              const SizedBox(height: 4),
              FadeSlideIn(
                index: 4,
                child: Center(
                    child: TextAction('Scan struk',
                        icon: Icons.document_scanner_outlined,
                        onTap: () => _scan(context))),
              ),
              const SizedBox(height: 28),
              FadeSlideIn(
                index: 5,
                child: Row(children: [
                  const Text('Riwayat',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (bill.history.length > 3)
                    TextAction('Lihat Semua', onTap: onSeeAll),
                ]),
              ),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                const FadeSlideIn(
                  index: 6,
                  child: AppCard(
                    padding: EdgeInsets.all(20),
                    child: Row(children: [
                      Icon(Icons.hourglass_empty_rounded, color: C.muted),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                            'Belum ada patungan. Mulai dari tombol di atas.',
                            style: TextStyle(color: C.muted, height: 1.4)),
                      ),
                    ]),
                  ),
                )
              else
                for (var i = 0; i < recent.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FadeSlideIn(
                        index: 6 + i, child: HistoryTile(recent[i])),
                  ),
            ]);
      },
    );
  }
}
