import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ads.dart';
import 'controller.dart';
import 'models.dart';
import 'result.dart';
import 'theme.dart';
import 'widgets.dart';

class TaxScreen extends StatefulWidget {
  const TaxScreen({super.key});
  @override
  State<TaxScreen> createState() => _TaxScreenState();
}

class _TaxScreenState extends State<TaxScreen> {
  bool _busy = false;

  Future<void> _next() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await showBillInterstitial(context, billId: bill.billId);
      if (!mounted) return;
      await Navigator.of(context).push(slideRoute(const ResultScreen()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: bill,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Rincian Tagihan')),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  children: [
                    const StepHeader(
                        step: 2,
                        title: 'Pajak & biaya layanan',
                        subtitle:
                            'Sesuaikan biaya tambahan dari struk belanja.'),
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      child: _FeeCard(
                        icon: Icons.receipt_long_outlined,
                        title: 'Pajak resto (PB1 / PPN)',
                        hint: 'Standar umum restoran',
                        value: bill.taxPercent,
                        fixedAmount: bill.taxFixed,
                        presets: const [0, 10, 11],
                        amount: bill.taxAmount,
                        onChanged: bill.setTax,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      index: 1,
                      child: _FeeCard(
                        icon: Icons.room_service_outlined,
                        title: 'Biaya layanan',
                        hint: 'Service charge tempat',
                        value: bill.servicePercent,
                        fixedAmount: bill.serviceFixed,
                        presets: const [0, 5, 7],
                        amount: bill.serviceAmount,
                        onChanged: bill.setService,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      index: 2,
                      child: AppCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(children: [
                          _AmountRow(
                            icon: Icons.sell_outlined,
                            title: 'Diskon',
                            hint: 'Potongan harga (Rp)',
                            value: bill.discount,
                            onChanged: bill.setDiscount,
                          ),
                          const SizedBox(height: 14),
                          _AmountRow(
                            icon: Icons.delivery_dining_outlined,
                            title: 'Ongkir',
                            hint: 'Biaya kirim (Rp), dibagi rata',
                            value: bill.shipping,
                            onChanged: bill.setShipping,
                          ),
                          if (bill.subtotal > 0 &&
                              bill.discount > bill.subtotal) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Diskon dibatasi ke subtotal ${rp(bill.subtotal)}.',
                              style: const TextStyle(
                                  color: C.amber, fontSize: 12.5),
                            ),
                          ],
                        ]),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      index: 3,
                      child: AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(children: [
                          _Line('Subtotal pesanan', bill.subtotal),
                          if (bill.discountAmount > 0) ...[
                            const SizedBox(height: 12),
                            _Line('Diskon', -bill.discountAmount,
                                color: C.lime),
                          ],
                          if (bill.taxPercent > 0 || bill.taxFixed != null) ...[
                            const SizedBox(height: 12),
                            _Line(
                                bill.taxFixed != null
                                    ? 'Pajak (dari struk)'
                                    : 'Pajak (${bill.taxPercent}%)',
                                bill.taxAmount),
                          ],
                          if (bill.servicePercent > 0 ||
                              bill.serviceFixed != null) ...[
                            const SizedBox(height: 12),
                            _Line(
                                bill.serviceFixed != null
                                    ? 'Layanan (dari struk)'
                                    : 'Layanan (${bill.servicePercent}%)',
                                bill.serviceAmount),
                          ],
                          if (bill.shipping > 0) ...[
                            const SizedBox(height: 12),
                            _Line('Ongkir', bill.shipping),
                          ],
                          const Divider(color: C.line, height: 28),
                          Row(children: [
                            const Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Total tagihan',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16)),
                                    SizedBox(height: 2),
                                    Text('Siap dibagi per orang',
                                        style: TextStyle(
                                            color: C.muted, fontSize: 12)),
                                  ]),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                                child: Money(bill.total,
                                    size: 24, weight: FontWeight.w800)),
                          ]),
                        ]),
                      ),
                    ),
                  ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: PrimaryButton('Lanjut',
                  icon: Icons.arrow_forward_rounded,
                  iconAfter: true,
                  onPressed: _busy ? null : _next),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.color = C.text});
  final String label;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: const TextStyle(color: C.muted))),
        const SizedBox(width: 12),
        Flexible(child: Money(value, size: 15, color: color)),
      ]);
}

class _FeeCard extends StatefulWidget {
  const _FeeCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.value,
    required this.presets,
    required this.amount,
    required this.onChanged,
    this.fixedAmount,
  });
  final IconData icon;
  final String title, hint;
  final int value, amount;

  /// Nominal persis dari struk; bila ada, persen tidak dipakai.
  final int? fixedAmount;
  final List<int> presets;
  final ValueChanged<int> onChanged;
  @override
  State<_FeeCard> createState() => _FeeCardState();
}

class _FeeCardState extends State<_FeeCard> {
  late final TextEditingController _c =
      TextEditingController(text: '${widget.value}');

  @override
  void didUpdateWidget(covariant _FeeCard old) {
    super.didUpdateWidget(old);
    final cur = int.tryParse(_c.text) ?? 0;
    if (cur != widget.value) {
      final t = '${widget.value}';
      _c.value = TextEditingValue(
          text: t, selection: TextSelection.collapsed(offset: t.length));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: a(C.primary, .16),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(widget.icon, color: C.primarySoft, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 2),
              Text(
                  widget.fixedAmount != null
                      ? 'Nominal persis dari struk'
                      : widget.hint,
                  style: const TextStyle(color: C.muted, fontSize: 12.5)),
            ]),
          ),
          if (widget.fixedAmount != null)
            SizedBox(
              width: 110,
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Money(widget.fixedAmount!, size: 14, weight: FontWeight.w700),
                const SizedBox(height: 2),
                const Text('dari struk',
                    style: TextStyle(
                        color: C.lime,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ]),
            )
          else
            SizedBox(
              width: 84,
              child: TextField(
                controller: _c,
                textAlign: TextAlign.center,
                maxLength: 3,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (v) => widget.onChanged(int.tryParse(v) ?? 0),
                decoration: fieldDecoration('0', suffix: '%'),
              ),
            ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (final p in widget.presets) ...[
            _Chip('$p%',
                selected: widget.fixedAmount == null && widget.value == p,
                onTap: () => widget.onChanged(p)),
            const SizedBox(width: 8),
          ],
          const Spacer(),
          Flexible(
              child: Money(widget.amount,
                  size: 14, weight: FontWeight.w600, color: C.muted)),
        ]),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, {required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? C.primary : C.surface2,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : C.muted)),
        ),
      );
}

class _AmountRow extends StatefulWidget {
  const _AmountRow(
      {required this.icon,
      required this.title,
      required this.hint,
      required this.value,
      required this.onChanged});
  final IconData icon;
  final String title, hint;
  final int value;
  final ValueChanged<int> onChanged;
  @override
  State<_AmountRow> createState() => _AmountRowState();
}

class _AmountRowState extends State<_AmountRow> {
  late final TextEditingController _c =
      TextEditingController(text: widget.value > 0 ? '${widget.value}' : '');

  @override
  void didUpdateWidget(covariant _AmountRow old) {
    super.didUpdateWidget(old);
    final cur = int.tryParse(_c.text) ?? 0;
    if (cur != widget.value) {
      final t = widget.value > 0 ? '${widget.value}' : '';
      _c.value = TextEditingValue(
          text: t, selection: TextSelection.collapsed(offset: t.length));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: a(C.primary, .16),
              borderRadius: BorderRadius.circular(14)),
          child: Icon(widget.icon, color: C.primarySoft, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.title,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(widget.hint,
                style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ]),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 116,
          child: TextField(
            controller: _c,
            textAlign: TextAlign.right,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) => widget.onChanged(int.tryParse(v) ?? 0),
            decoration: fieldDecoration('0', prefix: 'Rp '),
          ),
        ),
      ]);
}
