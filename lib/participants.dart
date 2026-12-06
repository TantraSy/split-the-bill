import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'controller.dart';
import 'models.dart';
import 'paywall.dart';
import 'premium.dart';
import 'split_engine.dart';
import 'tax.dart';
import 'theme.dart';
import 'widgets.dart';

class ParticipantsScreen extends StatefulWidget {
  const ParticipantsScreen({super.key});
  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  final _name = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _missing() {
    if (bill.people.length < 2) return 'Tambahkan minimal 2 peserta dulu.';
    if (isOverFreeMenuLimit(bill.menuCount, premium: premium.isPremium)) {
      return receiptLimitMessage(bill.menuCount);
    }
    return 'Ketuk "Detail" pada peserta untuk menambah pesanannya.';
  }

  void _add() {
    bill.addPerson(_name.text);
    _name.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([bill, premium]),
      builder: (context, _) {
        final overLimit =
            isOverFreeMenuLimit(bill.menuCount, premium: premium.isPremium);
        final ready =
            bill.people.length >= 2 && bill.subtotal > 0 && !overLimit;
        return Scaffold(
          appBar: AppBar(title: const Text('Patungan Baru')),
          body: SafeArea(
            child: Column(children: [
              Expanded(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    children: [
                      const StepHeader(
                          step: 1,
                          title: 'Siapa saja yang ikut?',
                          subtitle:
                              'Tambahkan peserta, lalu catat pesanannya.'),
                      const SizedBox(height: 24),
                      if (overLimit) ...[
                        _FreeLimitBanner(count: bill.menuCount),
                        const SizedBox(height: 16),
                      ],
                      Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _name,
                            focusNode: _focus,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _add(),
                            decoration: fieldDecoration('Nama peserta'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Pressable(
                          onTap: _add,
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle, gradient: C.gradient),
                            child: const Icon(Icons.add_rounded,
                                color: Colors.white),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 20),
                      if (bill.receiptItems.isNotEmpty) ...[
                        const _ReceiptCard(),
                        const SizedBox(height: 16),
                      ],
                      if (bill.people.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 36),
                          child: Center(
                              child: Text('Belum ada peserta.',
                                  style: TextStyle(color: C.muted))),
                        )
                      else ...[
                        for (final p in bill.people)
                          Padding(
                            key: ValueKey(p.id),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Dismissible(
                              key: ValueKey('d${p.id}'),
                              direction: DismissDirection.endToStart,
                              onDismissed: (_) {
                                final index = bill.people.indexOf(p);
                                final wasPayer = bill.payerId == p.id;
                                bill.removePerson(p.id);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(
                                    content: Text('${p.name} dihapus'),
                                    action: SnackBarAction(
                                      label: 'Urungkan',
                                      onPressed: () => bill.restorePerson(
                                          p, index,
                                          wasPayer: wasPayer),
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
                              child: FadeSlideIn(child: _PersonCard(p)),
                            ),
                          ),
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                              'Geser kartu ke kiri untuk menghapus peserta.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: C.muted, fontSize: 12.5)),
                        ),
                      ],
                    ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (!ready)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(_missing(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: C.amber, fontSize: 13)),
                    ),
                  PrimaryButton('Lanjut',
                      icon: Icons.arrow_forward_rounded,
                      iconAfter: true,
                      dimmed: !ready, onPressed: () {
                    if (!ready) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(
                          content: Text(_missing()),
                          action: overLimit
                              ? SnackBarAction(
                                  label: 'Premium',
                                  onPressed: () => openPaywall(
                                    context,
                                    reason: receiptLimitMessage(bill.menuCount),
                                  ),
                                )
                              : null,
                        ));
                      return;
                    }
                    Navigator.of(context).push(slideRoute(const TaxScreen()));
                  }),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard(this.p);
  final Person p;
  @override
  Widget build(BuildContext context) {
    final isPayer = bill.payerId == p.id;
    return AppCard(
      child: Row(children: [
        Avatar(p.name),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                  child: Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16))),
              if (isPayer) ...[
                const SizedBox(width: 8),
                const Pill('Penalang')
              ],
            ]),
            const SizedBox(height: 4),
            Text('${p.items.length} pesanan · ${rp(p.subtotal)}',
                style: const TextStyle(color: C.muted, fontSize: 13)),
          ]),
        ),
        const SizedBox(width: 8),
        SoftButton('Detail',
            icon: Icons.keyboard_arrow_up_rounded,
            onTap: () => showOrderSheet(context, p.id)),
      ]),
    );
  }
}

void showOrderSheet(BuildContext context, String personId) =>
    showSheet(context, (_) => _OrderSheet(personId));

class _OrderSheet extends StatelessWidget {
  const _OrderSheet(this.personId);
  final String personId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([bill, premium]),
      builder: (context, _) {
        final p = bill.personById(personId);
        if (p == null) return const SizedBox.shrink();
        final canAdd =
            canAddMenuItem(bill.menuCount, premium: premium.isPremium);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Avatar(p.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pesanan ${p.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w800)),
                          const Text('Sesuaikan menu yang dipesan',
                              style: TextStyle(color: C.muted, fontSize: 13)),
                        ]),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: C.muted)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  const Expanded(
                      child: Text('Dia yang menalangi',
                          style: TextStyle(fontWeight: FontWeight.w600))),
                  Switch(
                      value: bill.payerId == p.id,
                      onChanged: (v) {
                        if (v) bill.setPayer(p.id);
                      }),
                ]),
                if (bill.receiptItems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Builder(builder: (_) {
                    final open = bill.receiptItems
                        .where((l) => bill.remainingOf(l) > 0)
                        .toList();
                    if (open.isEmpty) {
                      return const Text('Semua menu struk sudah dibagi.',
                          style: TextStyle(color: C.muted, fontSize: 12.5));
                    }
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                              'Dari struk · ketuk untuk menambah 1 porsi',
                              style: TextStyle(color: C.muted, fontSize: 12.5)),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 130),
                            child: SingleChildScrollView(
                              child: Wrap(spacing: 8, runSpacing: 8, children: [
                                for (final l in open)
                                  ActionChip(
                                    label: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 240),
                                      child: Text(
                                        '${bill.remainingOf(l) > 1 ? '${bill.remainingOf(l)}× ' : ''}${l.name} · ${rp(l.price)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    onPressed: () =>
                                        bill.assignReceiptItem(p.id, l),
                                  ),
                              ]),
                            ),
                          ),
                        ]);
                  }),
                ],
                const SizedBox(height: 12),
                Flexible(
                  child: p.items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                              child: Text('Belum ada pesanan.',
                                  style: TextStyle(color: C.muted))),
                        )
                      : ListView(shrinkWrap: true, children: [
                          for (final it in p.items)
                            _ItemTile(personId: p.id, item: it)
                        ]),
                ),
                TextAction(
                  premium.isPremium
                      ? 'Tambah menu'
                      : 'Tambah menu · ${bill.menuCount}/$freeMenuLimit',
                  icon: canAdd
                      ? Icons.add_circle_outline_rounded
                      : Icons.lock_outline_rounded,
                  color: canAdd ? C.primarySoft : C.amber,
                  onTap: () => _showAddItem(context, p.id),
                ),
                const Divider(color: C.line, height: 24),
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Subtotal',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 16)),
                          SizedBox(height: 2),
                          Text('Belum termasuk pajak & servis',
                              style: TextStyle(color: C.muted, fontSize: 12)),
                        ]),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                      child:
                          Money(p.subtotal, size: 22, weight: FontWeight.w800)),
                ]),
                const SizedBox(height: 16),
                PrimaryButton('Selesai',
                    icon: Icons.check_rounded,
                    iconAfter: true,
                    onPressed: () => Navigator.pop(context)),
              ]),
        );
      },
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.personId, required this.item});
  final String personId;
  final OrderItem item;
  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey(item.id),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        decoration: BoxDecoration(
            color: C.surface2, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: a(C.primary, .16),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.restaurant_rounded,
                size: 18, color: C.primarySoft),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                item.groupId != null && bill.groupSize(item.groupId) > 1
                    ? 'patungan ${bill.groupSize(item.groupId)} orang · bagian ${rp(item.price)}'
                    : '${item.qty}× · ${rp(item.price)}',
                style: const TextStyle(color: C.muted, fontSize: 12),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Money(item.total, size: 15),
          if (item.qty == 1 && item.groupId == null)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Bagi porsi',
              onPressed: () => showShareItemSheet(context, personId, item),
              icon: const Icon(Icons.people_alt_outlined,
                  size: 18, color: C.primarySoft),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () async {
              if (item.groupId != null) {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus porsi bersama?'),
                    content: Text(
                        'Porsi ini dibagi ke ${bill.groupSize(item.groupId)} orang. '
                        'Menghapusnya akan menghapus semua bagian.'),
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
                if (ok != true) return;
              }
              bill.removeItem(personId, item.id);
            },
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: C.muted),
          ),
        ]),
      );
}

Future<void> _showAddItem(BuildContext context, String personId) async {
  if (!canAddMenuItem(bill.menuCount, premium: premium.isPremium)) {
    await showFreeLimitDialog(context, message: manualLimitMessage());
    return;
  }
  if (!context.mounted) return;
  await showSheet(
    context,
    (_) => _ItemFormSheet(
      title: 'Tambah menu',
      submitLabel: 'Tambah',
      onSubmit: (name, qty, price) => bill.addItem(personId, name, qty, price),
    ),
  );
}

void _showEditLine(BuildContext context, OrderItem line) => showSheet(
      context,
      (_) => _ItemFormSheet(
        title: 'Koreksi menu struk',
        submitLabel: 'Simpan',
        name: line.name,
        qty: line.qty,
        price: line.price,
        onSubmit: (name, qty, price) =>
            bill.updateReceiptLine(line.id, name, qty, price),
        onDelete: () => bill.deleteReceiptLine(line.id),
      ),
    );

class _ItemFormSheet extends StatefulWidget {
  const _ItemFormSheet({
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    this.name = '',
    this.qty = 1,
    this.price = 0,
    this.onDelete,
  });
  final String title, submitLabel, name;
  final int qty, price;
  final void Function(String name, int qty, int price) onSubmit;
  final VoidCallback? onDelete;
  @override
  State<_ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends State<_ItemFormSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.name);
  late final TextEditingController _price =
      TextEditingController(text: widget.price > 0 ? '${widget.price}' : '');
  late int _qty = widget.qty;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  int get _priceValue => int.tryParse(_price.text) ?? 0;
  bool get _valid => _name.text.trim().isNotEmpty && _priceValue > 0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              autofocus: widget.name.isEmpty,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: fieldDecoration('Nama menu'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Container(
                decoration: BoxDecoration(
                    color: C.surface2, borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  IconButton(
                      onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      icon: const Icon(Icons.remove_rounded)),
                  SizedBox(
                      width: 24,
                      child: Text('$_qty',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16))),
                  IconButton(
                      onPressed: () => setState(() => _qty++),
                      icon: const Icon(Icons.add_rounded)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: fieldDecoration('Harga satuan', prefix: 'Rp '),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            PrimaryButton(widget.submitLabel,
                icon: Icons.check_rounded,
                iconAfter: true,
                onPressed: _valid
                    ? () {
                        widget.onSubmit(_name.text, _qty, _priceValue);
                        Navigator.pop(context);
                      }
                    : null),
            if (widget.onDelete != null)
              Center(
                child: TextAction('Hapus menu ini',
                    icon: Icons.delete_outline_rounded,
                    color: C.danger, onTap: () {
                  widget.onDelete!();
                  Navigator.pop(context);
                }),
              ),
          ]),
    );
  }
}

class _FreeLimitBanner extends StatelessWidget {
  const _FreeLimitBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => AppCard(
        border: a(C.amber, .5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.lock_outline_rounded, color: C.amber, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Batas paket Gratis',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              Pill('$count item', color: C.amber),
            ]),
            const SizedBox(height: 8),
            Text(
              receiptLimitMessage(count),
              style:
                  const TextStyle(color: C.muted, fontSize: 12.5, height: 1.45),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: SoftButton(
                'Buka Premium',
                icon: Icons.workspace_premium_rounded,
                onTap: () => openPaywall(
                  context,
                  reason: receiptLimitMessage(count),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Daftar menu hasil scan. Menu tidak pernah hilang dari sini;
/// menghapus pesanan peserta otomatis mengembalikan sisa porsinya.
class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: bill, builder: (context, _) => _card(context));

  Widget _card(BuildContext context) {
    final lines = bill.receiptItems;
    final expected = bill.receiptExpectedTotal;
    final printed = bill.receiptTotal;
    return AppCard(
      border: a(C.primary, .4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.document_scanner_outlined,
              color: C.primarySoft, size: 20),
          const SizedBox(width: 10),
          const Expanded(
              child: Text('Menu dari struk',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          Pill('${lines.length} menu'),
        ]),
        const SizedBox(height: 4),
        const Text(
            'Ketuk menu untuk mengoreksi, ikon orang untuk membagi satu porsi.',
            style: TextStyle(color: C.muted, fontSize: 12.5, height: 1.4)),
        const SizedBox(height: 10),
        for (final l in lines)
          Row(
            key: ValueKey(l.id),
            children: [
              Expanded(
                child: Pressable(
                  onTap: () => _showEditLine(context, l),
                  scale: .98,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14)),
                              const SizedBox(height: 2),
                              Text(
                                bill.remainingOf(l) == 0
                                    ? 'Sudah dibagi semua · ${l.qty}× ${rp(l.price)}'
                                    : 'Sisa ${bill.remainingOf(l)} dari ${l.qty} · ${rp(l.price)}/porsi',
                                style: TextStyle(
                                    color: bill.remainingOf(l) == 0
                                        ? C.lime
                                        : C.muted,
                                    fontSize: 12),
                              ),
                            ]),
                      ),
                      const SizedBox(width: 10),
                      Money(l.total, size: 14),
                      const SizedBox(width: 6),
                      const Icon(Icons.edit_outlined, size: 16, color: C.muted),
                    ]),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Bagi satu porsi',
                onPressed: bill.remainingOf(l) > 0
                    ? () => showSharePortionSheet(context, l)
                    : null,
                icon: Icon(
                  Icons.people_alt_outlined,
                  size: 18,
                  color:
                      bill.remainingOf(l) > 0 ? C.primarySoft : a(C.muted, .4),
                ),
              ),
            ],
          ),
        if (bill.discount > 0) ...[
          const Divider(color: C.line, height: 16),
          Row(children: [
            const Expanded(
                child: Text('Diskon struk',
                    style: TextStyle(color: C.muted, fontSize: 13))),
            Money(-bill.discount,
                size: 13, weight: FontWeight.w600, color: C.lime),
          ]),
        ],
        if (printed != null) ...[
          const SizedBox(height: 10),
          expected == printed
              ? Pill('Cocok dengan total struk ${rp(printed)}',
                  color: C.lime, icon: Icons.check_rounded)
              : Pill(
                  'Selisih ${rp((expected - printed).abs())} dari total struk ${rp(printed)}. Periksa harga.',
                  color: C.amber,
                  icon: Icons.warning_amber_rounded),
        ],
      ]),
    );
  }
}
// ---------------------------------------------------------------- bagi porsi

void showSharePortionSheet(BuildContext context, OrderItem line) => showSheet(
      context,
      (_) => _SharePeopleSheet(
        title: 'Bagi ${line.name}',
        price: line.price,
        note: 'Satu porsi ${rp(line.price)} dibagi rata ke beberapa orang. '
            'Sisa porsi saat ini: ${bill.remainingOf(line)}.',
        canShare: bill.remainingOf(line) > 0,
        initial: const [],
        onConfirm: (ids) => bill.shareReceiptPortion(line, ids),
      ),
    );

void showShareItemSheet(
        BuildContext context, String personId, OrderItem item) =>
    showSheet(
      context,
      (_) => _SharePeopleSheet(
        title: 'Bagi ${item.name}',
        price: item.total,
        note: 'Item ini akan dipindahkan menjadi satu porsi bersama.',
        canShare: true,
        initial: [personId],
        onConfirm: (ids) => bill.shareItem(personId, item.id, ids),
      ),
    );

class _SharePeopleSheet extends StatefulWidget {
  const _SharePeopleSheet({
    required this.title,
    required this.price,
    required this.note,
    required this.canShare,
    required this.initial,
    required this.onConfirm,
  });
  final String title, note;
  final int price;
  final bool canShare;
  final List<String> initial;
  final ValueChanged<List<String>> onConfirm;
  @override
  State<_SharePeopleSheet> createState() => _SharePeopleSheetState();
}

class _SharePeopleSheetState extends State<_SharePeopleSheet> {
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = {...widget.initial};
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: bill,
      builder: (context, _) {
        final ids = [
          for (final id in _selected)
            if (bill.personById(id) != null) id
        ];
        final shares = ids.length < 2
            ? <int>[]
            : allocate(widget.price, List.filled(ids.length, 1));
        final shareOf = {
          for (var i = 0; i < ids.length; i++) ids[i]: shares[i]
        };
        final ready =
            widget.canShare && ids.length >= 2 && bill.people.length >= 2;
        return Padding(
          padding: EdgeInsets.fromLTRB(
              24, 0, 24, 20 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(widget.note,
                    style: const TextStyle(
                        color: C.muted, fontSize: 13, height: 1.4)),
                const SizedBox(height: 12),
                if (bill.people.length < 2)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Butuh minimal 2 peserta untuk membagi porsi.',
                        style: TextStyle(color: C.amber)),
                  )
                else
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(children: [
                        for (final p in bill.people)
                          CheckboxListTile(
                            value: _selected.contains(p.id),
                            onChanged: (v) => setState(() {
                              if (v == true) {
                                _selected.add(p.id);
                              } else {
                                _selected.remove(p.id);
                              }
                            }),
                            title: Text(p.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: shareOf.containsKey(p.id)
                                ? Text('Bagian ${rp(shareOf[p.id]!)}',
                                    style: const TextStyle(
                                        color: C.primarySoft, fontSize: 12))
                                : null,
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          ),
                      ]),
                    ),
                  ),
                const SizedBox(height: 12),
                PrimaryButton('Bagi porsi',
                    icon: Icons.people_alt_rounded,
                    onPressed: ready
                        ? () {
                            widget.onConfirm(ids);
                            Navigator.pop(context);
                          }
                        : null),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    widget.canShare
                        ? 'Pilih minimal 2 orang.'
                        : 'Semua porsi sudah dibagi.',
                    style: const TextStyle(color: C.muted, fontSize: 12.5),
                  ),
                ),
              ]),
        );
      },
    );
  }
}
