import 'package:flutter/material.dart';
import 'controller.dart';
import 'history_detail.dart';
import 'models.dart';
import 'widgets.dart';
import 'theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: bill,
        builder: (context, _) {
          final list = bill.history;
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            itemCount: list.isEmpty ? 2 : list.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return const _HistoryHeader();
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(
                      child: Text('Belum ada riwayat.',
                          style: TextStyle(color: C.muted))),
                );
              }
              final e = list[i - 1];
              return Padding(
                key: ValueKey(e.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: Dismissible(
                  key: ValueKey('d${e.id}'),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) {
                    final index = bill.history.indexOf(e);
                    bill.removeHistory(e.id);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                        content: Text('${e.title} dihapus'),
                        action: SnackBarAction(
                          label: 'Urungkan',
                          onPressed: () => bill.restoreHistory(e, index),
                        ),
                      ));
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 22),
                    decoration: BoxDecoration(
                        color: a(C.danger, .15),
                        borderRadius: BorderRadius.circular(22)),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: C.danger),
                  ),
                  child: HistoryTile(e),
                ),
              );
            },
          );
        },
      );
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader();
  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Riwayat',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5)),
          SizedBox(height: 6),
          Text('Geser ke kiri untuk menghapus.',
              style: TextStyle(color: C.muted)),
          SizedBox(height: 20),
        ],
      );
}

class HistoryTile extends StatelessWidget {
  const HistoryTile(this.e, {super.key});
  final HistoryEntry e;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: () =>
            Navigator.of(context).push(slideRoute(HistoryDetailScreen(e))),
        scale: .98,
        child: AppCard(
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: a(C.primary, .16),
                  borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.receipt_long_outlined,
                  color: C.primarySoft, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 3),
                    Text('${tgl(e.date)} · ${e.count} orang',
                        style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ]),
            ),
            const SizedBox(width: 12),
            Money(e.total, size: 16),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: C.muted, size: 20),
          ]),
        ),
      );
}