import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'controller.dart';
import 'models.dart';
import 'paywall.dart';
import 'premium.dart';
import 'theme.dart';
import 'widgets.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => bill.saveToHistory());
  }

  Future<bool> _ensurePremium(String reason) async {
    if (premium.isPremium) return true;
    final ok = await openPaywall(context, reason: reason);
    return mounted && ok && premium.isPremium;
  }

  Future<void> _copy() async {
    if (!await _ensurePremium(
      'Salin ringkasan terkunci di paket Gratis. Buka Premium untuk '
      'menyalin dan membagikan hasil patungan.',
    )) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: bill.shareText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text('Ringkasan disalin. Tempel ke WhatsApp atau grup.')));
  }

  Future<void> _share() async {
    if (!await _ensurePremium(
      'Bagikan ke WhatsApp terkunci di paket Gratis. Buka Premium untuk '
      'mengirim hasil patungan.',
    )) {
      return;
    }
    if (!mounted) return;
    final box = context.findRenderObject();
    final origin =
        box is RenderBox ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await Share.share(
        bill.shareText(),
        subject: 'Hasil patungan ${rp(bill.total)}',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      await _copy();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            content: Text(
                'Aplikasi berbagi tidak tersedia. Ringkasan sudah disalin.')));
    }
  }

  void _startOver() {
    bill.reset();
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([bill, premium]),
      builder: (context, _) {
        final payer = bill.payer;
        if (payer == null) return const Scaffold();
        final others = bill.people.where((p) => p.id != payer.id).toList();
        final waiting = bill.waitingCount;
        return Scaffold(
          appBar: AppBar(title: const Text('Hasil Patungan')),
          body: SafeArea(
            child: Column(children: [
              Expanded(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    children: [
                      const StepHeader(
                          step: 3,
                          title: 'Beres, ini hitungannya',
                          subtitle:
                              'Ketuk status untuk menandai yang sudah transfer.'),
                      const SizedBox(height: 24),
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
                                const Text('Total tagihan',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 6),
                                Money(bill.total,
                                    size: 32,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                    align: Alignment.centerLeft),
                                const SizedBox(height: 16),
                                Row(children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                          color: Colors.white.withAlpha(46),
                                          borderRadius:
                                              BorderRadius.circular(20)),
                                      child: Text(
                                          'Ditalangi oleh ${payer.name}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text('${bill.people.length} orang',
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5)),
                                ]),
                              ]),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(children: [
                        Expanded(
                          child: Text('Transfer ke ${payer.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                        Text(waiting > 0 ? '$waiting menunggu' : 'Semua lunas',
                            style: TextStyle(
                                color: waiting > 0 ? C.muted : C.lime,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 12),
                      for (var i = 0; i < others.length; i++)
                        Padding(
                          key: ValueKey(others[i].id),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FadeSlideIn(
                              index: i + 1, child: _ShareCard(others[i])),
                        ),
                      FadeSlideIn(
                        index: others.length + 1,
                        child: AppCard(
                          border: a(C.primary, .35),
                          child: Row(children: [
                            Avatar(payer.name, strong: true),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Flexible(
                                          child: Text(payer.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16))),
                                      const SizedBox(width: 8),
                                      const Pill('Penalang'),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(
                                        'Porsi sendiri ${rp(bill.breakdownOf(payer).total)}',
                                        style: const TextStyle(
                                            color: C.muted, fontSize: 13)),
                                  ]),
                            ),
                            const SizedBox(width: 8),
                            const Pill('Penerima', color: C.lime),
                          ]),
                        ),
                      ),
                    ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (!premium.isPremium)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Center(
                        child: Text(
                          'Bagikan & salin aktif di paket Premium.',
                          style: TextStyle(color: C.muted, fontSize: 11.5),
                        ),
                      ),
                    ),
                  PrimaryButton('Bagikan Hasil',
                      icon: premium.isPremium
                          ? Icons.ios_share_rounded
                          : Icons.lock_outline_rounded,
                      onPressed: _share),
                  Center(
                    child: TextAction(
                        premium.isPremium
                            ? 'Salin ringkasan'
                            : 'Salin ringkasan · Premium',
                        icon: premium.isPremium
                            ? Icons.copy_rounded
                            : Icons.lock_outline_rounded,
                        color: C.muted,
                        onTap: _copy),
                  ),
                  TextAction('Mulai Baru', color: C.muted, onTap: _startOver),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard(this.p);
  final Person p;
  @override
  Widget build(BuildContext context) {
    final b = bill.breakdownOf(p);
    return AppCard(
      child: Row(children: [
        Avatar(p.name),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Pressable(
              onTap: () => bill.togglePaid(p.id),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: p.paid
                    ? const Pill('Lunas',
                        key: ValueKey('paid'),
                        color: C.lime,
                        icon: Icons.check_rounded)
                    : const Pill('Belum bayar',
                        key: ValueKey('unpaid'), color: C.amber),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Money(b.total, size: 18, weight: FontWeight.w800),
          const SizedBox(height: 8),
          SoftButton('Detail',
              icon: Icons.keyboard_arrow_down_rounded,
              onTap: () => _showDetail(context, p.id)),
        ]),
      ]),
    );
  }
}

void _showDetail(BuildContext context, String personId) =>
    showSheet(context, (_) {
      final p = bill.personById(personId);
      if (p == null) return const SizedBox.shrink();
      final b = bill.breakdownOf(p);
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Avatar(p.name),
                const SizedBox(width: 12),
                Expanded(
                    child: Text('Rincian ${p.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 16),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  for (final it in p.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Expanded(
                            child: Text('${it.qty}× ${it.name}',
                                maxLines: 1, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 12),
                        Flexible(
                            child: Money(it.total,
                                size: 14, weight: FontWeight.w600)),
                      ]),
                    ),
                ]),
              ),
              const Divider(color: C.line, height: 24),
              if (b.discount > 0) ...[
                _row('Diskon', -b.discount, color: C.lime),
                const SizedBox(height: 8)
              ],
              if (b.tax > 0) ...[
                _row(
                    bill.taxFixed != null
                        ? 'Pajak (dari struk)'
                        : 'Pajak (${bill.taxPercent}%)',
                    b.tax),
                const SizedBox(height: 8),
              ],
              if (b.service > 0) ...[
                _row(
                    bill.serviceFixed != null
                        ? 'Layanan (dari struk)'
                        : 'Layanan (${bill.servicePercent}%)',
                    b.service),
                const SizedBox(height: 8),
              ],
              if (b.shipping > 0) ...[
                _row('Ongkir (dibagi rata)', b.shipping),
                const SizedBox(height: 8)
              ],
              const Divider(color: C.line, height: 24),
              Row(children: [
                const Expanded(
                    child: Text('Total',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16))),
                Flexible(
                    child: Money(b.total, size: 22, weight: FontWeight.w800)),
              ]),
            ]),
      );
    });

Widget _row(String l, int v, {Color color = C.text}) => Row(children: [
      Expanded(child: Text(l, style: const TextStyle(color: C.muted))),
      const SizedBox(width: 12),
      Flexible(
          child: Money(v, size: 14, weight: FontWeight.w600, color: color)),
    ]);
