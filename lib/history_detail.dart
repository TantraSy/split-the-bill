import 'package:flutter/material.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen(this.entry, {super.key});
  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Riwayat')),
      body: SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              FadeSlideIn(
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: C.gradient,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                          color: a(C.primary, .35),
                          blurRadius: 24,
                          offset: const Offset(0, 10))
                    ],
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${tgl(e.date)} · ${e.count} orang',
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Money(e.total,
                            size: 32,
                            weight: FontWeight.w800,
                            color: Colors.white,
                            align: Alignment.centerLeft),
                        if (e.payer != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: Colors.white.withAlpha(46),
                                borderRadius: BorderRadius.circular(20)),
                            child: Text('Ditalangi oleh ${e.payer}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ]),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Rincian per orang',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Ketuk nama untuk melihat pesanannya.',
                  style: TextStyle(color: C.muted, fontSize: 13)),
              const SizedBox(height: 14),
              if (e.people.isEmpty)
                const AppCard(
                  child: Text(
                      'Rincian per orang tidak tersimpan untuk riwayat ini karena dibuat sebelum fitur detail ada.',
                      style: TextStyle(color: C.muted, height: 1.4)),
                )
              else
                for (var i = 0; i < e.people.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FadeSlideIn(
                        index: i + 1, child: _PersonSection(e.people[i], e)),
                  ),
            ]),
      ),
    );
  }
}

class _PersonSection extends StatefulWidget {
  const _PersonSection(this.p, this.entry);
  final HistoryPerson p;
  final HistoryEntry entry;
  @override
  State<_PersonSection> createState() => _PersonSectionState();
}

class _PersonSectionState extends State<_PersonSection> {
  bool _open = false;

  Widget _row(String l, int v, {Color color = C.text}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Expanded(
              child: Text(l,
                  style: const TextStyle(color: C.muted, fontSize: 13.5))),
          const SizedBox(width: 12),
          Flexible(
              child: Money(v, size: 14, weight: FontWeight.w600, color: color)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final e = widget.entry;
    return AppCard(
      border: p.isPayer ? a(C.primary, .35) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Pressable(
          onTap: () => setState(() => _open = !_open),
          scale: .98,
          child: Row(children: [
            Avatar(p.name, strong: p.isPayer),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 6),
                    if (p.isPayer)
                      const Pill('Penalang')
                    else
                      p.paid
                          ? const Pill('Lunas',
                              color: C.lime, icon: Icons.check_rounded)
                          : const Pill('Belum bayar', color: C.amber),
                  ]),
            ),
            const SizedBox(width: 8),
            Money(p.total, size: 17, weight: FontWeight.w800),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _open ? .5 : 0,
              duration: const Duration(milliseconds: 250),
              child:
                  const Icon(Icons.keyboard_arrow_down_rounded, color: C.muted),
            ),
          ]),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(color: C.line, height: 1),
                        const SizedBox(height: 14),
                        const Text('Pesanan',
                            style: TextStyle(
                                color: C.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .6)),
                        const SizedBox(height: 10),
                        if (p.items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text('Tidak ada pesanan.',
                                style:
                                    TextStyle(color: C.muted, fontSize: 13.5)),
                          ),
                        for (final it in p.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(children: [
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(it.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14)),
                                      Text('${it.qty}× ${rp(it.price)}',
                                          style: const TextStyle(
                                              color: C.muted, fontSize: 12)),
                                    ]),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                  child: Money(it.total,
                                      size: 14, weight: FontWeight.w600)),
                            ]),
                          ),
                        const Divider(color: C.line, height: 20),
                        _row('Subtotal pesanan', p.order),
                        if (p.discount > 0)
                          _row('Diskon', -p.discount, color: C.lime),
                        if (p.tax > 0)
                          _row(
                              e.taxIsAmount
                                  ? 'Pajak (dari struk)'
                                  : (e.taxPercent > 0
                                      ? 'Pajak (${e.taxPercent}%)'
                                      : 'Pajak'),
                              p.tax),
                        if (p.service > 0)
                          _row(
                              e.serviceIsAmount
                                  ? 'Layanan (dari struk)'
                                  : (e.servicePercent > 0
                                      ? 'Layanan (${e.servicePercent}%)'
                                      : 'Layanan'),
                              p.service),
                        if (p.shipping > 0)
                          _row('Ongkir (dibagi rata)', p.shipping),
                        const Divider(color: C.line, height: 16),
                        Row(children: [
                          const Expanded(
                              child: Text('Total',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15))),
                          Flexible(
                              child: Money(p.total,
                                  size: 18, weight: FontWeight.w800)),
                        ]),
                      ]),
                ),
        ),
      ]),
    );
  }
}
