import 'package:flutter/widgets.dart';
import 'models.dart';
import 'split_engine.dart';

class BillController extends ChangeNotifier {
  // ===== HOOK: sambungkan fitur lama di main.dart =====
  /// Dipanggil saat tombol "Scan struk" ditekan (kamera/galeri + OCR).
  Future<ScannedReceipt?> Function(BuildContext context)? onScanReceipt;

  /// Dipanggil setiap riwayat berubah (untuk disimpan ke penyimpanan lokal).
  void Function(List<HistoryEntry> history)? onHistoryChanged;

  /// Dipanggil setiap state berubah, untuk menyimpan draft patungan.
  void Function(Map<String, dynamic> draft)? onDraftChanged;
  // ====================================================

  String billId = DateTime.now().microsecondsSinceEpoch.toString();
  final people = <Person>[];
  final receiptItems = <OrderItem>[];
  final history = <HistoryEntry>[];
  String? payerId;
  int taxPercent = 10;
  int? taxFixed; // nominal pajak dari struk (menang atas persen)
  int servicePercent = 5;
  int? serviceFixed; // nominal layanan dari struk
  int discount = 0; // Rp, dipotong dari subtotal (dibagi proporsional)
  int shipping = 0; // Rp, ongkir (dibagi rata)
  int? receiptTotal; // total tercetak di struk (hasil scan)

  @override
  void notifyListeners() {
    super.notifyListeners();
    onDraftChanged?.call(toDraftJson());
  }

  int _pct(int v) => v < 0 ? 0 : (v > 100 ? 100 : v);

  Person? personById(String id) {
    for (final p in people) {
      if (p.id == id) return p;
    }
    return null;
  }

  Person? get payer => payerId == null ? null : personById(payerId!);

  int get subtotal => people.fold(0, (s, p) => s + p.subtotal);
  int get discountAmount => discount > subtotal ? subtotal : discount;
  int get _base => subtotal - discountAmount;
  int get taxAmount => taxFixed ?? (_base * taxPercent / 100).round();
  int get serviceAmount =>
      serviceFixed ?? (_base * servicePercent / 100).round();
  int get total => _base + taxAmount + serviceAmount + shipping;

  /// Perkiraan total struk dari baris yang terbaca (termasuk pajak/layanan),
  /// dipakai untuk mengecek apakah hasil OCR cocok dengan angka tercetak.
  int get receiptExpectedTotal {
    final d = discount > receiptItemsSum ? receiptItemsSum : discount;
    final base = receiptItemsSum - d;
    final t = taxFixed ?? (base * taxPercent / 100).round();
    final s = serviceFixed ?? (base * servicePercent / 100).round();
    return base + t + s;
  }

  /// Diskon, pajak, layanan dibagi proporsional dengan pesanan; ongkir dibagi rata.
  /// Sisa pembulatan ditanggung penalang supaya jumlah semua orang = total tagihan.
  int _part(int whole, Person p, {bool equal = false}) {
    final sub = subtotal;
    int raw(Person x) {
      if (equal) return people.isEmpty ? 0 : (whole / people.length).round();
      return sub == 0 ? 0 : (whole * x.subtotal / sub).round();
    }

    if (p.id == payerId) {
      return whole -
          people.where((x) => x.id != p.id).fold(0, (s, x) => s + raw(x));
    }
    return raw(p);
  }

  Breakdown breakdownOf(Person p) => Breakdown(
        p.subtotal,
        _part(discountAmount, p),
        _part(taxAmount, p),
        _part(serviceAmount, p),
        _part(shipping, p, equal: true),
      );

  // ---- struk ----
  /// Jumlah porsi yang sudah dibagikan. Satu porsi bersama (groupId)
  /// dihitung satu, berapa pun jumlah orang yang berbagi.
  int assignedQty(String lineId) {
    final groups = <String>{};
    var qty = 0;
    for (final p in people) {
      for (final it in p.items) {
        if (it.sourceId != lineId) continue;
        if (it.groupId != null) {
          groups.add(it.groupId!);
        } else {
          qty += it.qty;
        }
      }
    }
    return qty + groups.length;
  }

  /// Berapa orang yang berbagi satu porsi dengan [groupId].
  int groupSize(String? groupId) {
    if (groupId == null) return 0;
    return people.fold(
        0, (s, p) => s + p.items.where((i) => i.groupId == groupId).length);
  }

  /// Sisa porsi sebuah baris struk yang belum dibagikan.
  int remainingOf(OrderItem line) => line.qty - assignedQty(line.id);

  int get receiptItemsSum => receiptItems.fold(0, (s, i) => s + i.total);

  /// Jumlah menu pada tagihan untuk batas paket Gratis.
  ///
  /// Baris struk dihitung satu per baris (qty tidak menambah hitungan).
  /// Item manual dihitung satu per item, dan satu porsi bersama dihitung
  /// satu kali meskipun dibagi ke beberapa orang.
  int get menuCount {
    var count = receiptItems.length;
    final groups = <String>{};
    for (final p in people) {
      for (final it in p.items) {
        if (it.sourceId != null) continue; // sudah dihitung dari baris struk
        if (it.groupId != null) {
          if (groups.add(it.groupId!)) count++;
        } else {
          count++;
        }
      }
    }
    return count;
  }

  int get waitingCount =>
      people.where((p) => p.id != payerId && !p.paid).length;

  // ---- peserta ----
  void addPerson(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    final p = Person(n);
    people.add(p);
    payerId ??= p.id;
    notifyListeners();
  }

  void removePerson(String id) {
    people.removeWhere((p) => p.id == id);
    if (payerId == id) payerId = people.isEmpty ? null : people.first.id;
    notifyListeners();
  }

  /// Mengembalikan peserta yang telanjur dihapus (untuk tombol "Urungkan").
  void restorePerson(Person p, int index, {bool wasPayer = false}) {
    if (people.any((x) => x.id == p.id)) return;
    final i = index < 0 ? 0 : (index > people.length ? people.length : index);
    people.insert(i, p);
    if (wasPayer || payerId == null) payerId = p.id;
    notifyListeners();
  }

  void setPayer(String id) {
    payerId = id;
    notifyListeners();
  }

  void togglePaid(String id) {
    final p = personById(id);
    if (p == null) return;
    p.paid = !p.paid;
    if (history.any((h) => h.id == billId)) {
      saveToHistory(); // sinkronkan status lunas ke riwayat
    } else {
      notifyListeners();
    }
  }

  // ---- pesanan ----
  void addItem(String personId, String name, int qty, int price) {
    final p = personById(personId);
    if (p == null) return;
    p.items.add(OrderItem(name: name.trim(), qty: qty, price: price));
    notifyListeners();
  }

  void removeItem(String personId, String itemId) {
    final p = personById(personId);
    if (p == null) return;
    OrderItem? item;
    for (final i in p.items) {
      if (i.id == itemId) {
        item = i;
        break;
      }
    }
    if (item == null) return;
    if (item.groupId != null) {
      // Satu porsi bersama dihapus utuh supaya sisanya tidak menggantung.
      for (final x in people) {
        x.items.removeWhere((i) => i.groupId == item!.groupId);
      }
    } else {
      p.items.removeWhere((i) => i.id == itemId);
    }
    notifyListeners();
  }

  /// Menambahkan [qty] porsi dari baris struk ke seorang peserta.
  /// Baris struk tidak pernah hilang; sisa porsi dihitung dari yang sudah dibagikan,
  /// jadi menghapus item peserta otomatis mengembalikan porsinya.
  void assignReceiptItem(String personId, OrderItem line, {int qty = 1}) {
    final p = personById(personId);
    if (p == null) return;
    final n = qty < remainingOf(line) ? qty : remainingOf(line);
    if (n <= 0) return;
    for (final it in p.items) {
      // Hanya gabungkan dengan porsi milik sendiri, bukan porsi bersama.
      if (it.sourceId == line.id && it.groupId == null) {
        it.qty += n;
        notifyListeners();
        return;
      }
    }
    p.items.add(OrderItem(
        name: line.name, qty: n, price: line.price, sourceId: line.id));
    notifyListeners();
  }

  static int _groupSeq = 0;

  /// Membagi SATU porsi baris struk ke beberapa orang secara rata.
  /// Sisa pembulatan dibagikan memakai metode largest remainder, sehingga
  /// jumlah bagian semua orang tetap tepat sama dengan harga porsi.
  void shareReceiptPortion(OrderItem line, List<String> personIds) {
    final ids = <String>[];
    for (final id in personIds) {
      if (!ids.contains(id) && personById(id) != null) ids.add(id);
    }
    if (ids.length < 2 || remainingOf(line) <= 0) return;
    final shares = allocate(line.price, List.filled(ids.length, 1));
    final gid = 'g${DateTime.now().microsecondsSinceEpoch}_${_groupSeq++}';
    for (var i = 0; i < ids.length; i++) {
      personById(ids[i])!.items.add(OrderItem(
            name: line.name,
            qty: 1,
            price: shares[i],
            sourceId: line.id,
            groupId: gid,
          ));
    }
    notifyListeners();
  }

  /// Membagi satu item milik seorang peserta ke beberapa orang.
  /// Hanya untuk item berjumlah 1 yang belum merupakan porsi bersama.
  void shareItem(String ownerId, String itemId, List<String> personIds) {
    final owner = personById(ownerId);
    if (owner == null) return;
    OrderItem? item;
    for (final i in owner.items) {
      if (i.id == itemId) {
        item = i;
        break;
      }
    }
    if (item == null || item.qty != 1 || item.groupId != null) return;

    final ids = <String>[];
    for (final id in personIds) {
      if (!ids.contains(id) && personById(id) != null) ids.add(id);
    }
    if (ids.length < 2) return;

    final shares = allocate(item.total, List.filled(ids.length, 1));
    final gid = 'g${DateTime.now().microsecondsSinceEpoch}_${_groupSeq++}';
    owner.items.remove(item);
    for (var i = 0; i < ids.length; i++) {
      personById(ids[i])!.items.add(OrderItem(
            name: item.name,
            qty: 1,
            price: shares[i],
            sourceId: item.sourceId,
            groupId: gid,
          ));
    }
    notifyListeners();
  }

  void setReceipt(ScannedReceipt r) {
    receiptItems
      ..clear()
      ..addAll(r.items);
    // Struk yang tidak mencantumkan pajak/layanan berarti tidak ada tambahan.
    taxPercent = _pct(r.taxPercent ?? 0);
    taxFixed = r.taxAmount;
    servicePercent = _pct(r.servicePercent ?? 0);
    serviceFixed = r.serviceAmount;
    discount = r.discount;
    receiptTotal = r.receiptTotal;
    notifyListeners();
  }

  void updateReceiptLine(String id, String name, int qty, int price) {
    OrderItem? line;
    for (final l in receiptItems) {
      if (l.id != id) continue;
      l.name = name.trim().isEmpty ? l.name : name.trim();
      final min = assignedQty(id);
      l.qty = qty < min ? min : qty;
      l.price = price;
      line = l;
      break;
    }
    if (line == null) return;

    // Nama berlaku untuk semua item peserta dari baris ini.
    for (final p in people) {
      for (final it in p.items) {
        if (it.sourceId == id) it.name = line.name;
      }
    }

    // Porsi milik sendiri: harga satuan langsung diperbarui.
    for (final p in people) {
      for (final it in p.items) {
        if (it.sourceId == id && it.groupId == null) it.price = price;
      }
    }

    // Porsi bersama: bagi ulang harga baru ke seluruh anggotanya.
    final groups = <String>{};
    for (final p in people) {
      for (final it in p.items) {
        if (it.sourceId == id && it.groupId != null) groups.add(it.groupId!);
      }
    }
    for (final gid in groups) {
      final members = <OrderItem>[
        for (final p in people)
          for (final it in p.items)
            if (it.groupId == gid) it,
      ];
      if (members.isEmpty) continue;
      final shares = allocate(price, List.filled(members.length, 1));
      for (var i = 0; i < members.length; i++) {
        members[i].price = shares[i];
      }
    }
    notifyListeners();
  }

  void deleteReceiptLine(String id) {
    receiptItems.removeWhere((l) => l.id == id);
    for (final p in people) {
      p.items.removeWhere((i) => i.sourceId == id);
    }
    notifyListeners();
  }

  // ---- biaya ----
  void setTax(int v) {
    taxPercent = _pct(v);
    taxFixed =
        null; // pengguna memilih persen, nominal struk tidak dipakai lagi
    notifyListeners();
  }

  void setService(int v) {
    servicePercent = _pct(v);
    serviceFixed = null;
    notifyListeners();
  }

  void setDiscount(int v) {
    discount = v < 0 ? 0 : v;
    notifyListeners();
  }

  void setShipping(int v) {
    shipping = v < 0 ? 0 : v;
    notifyListeners();
  }

  // ---- siklus ----
  void reset() {
    people.clear();
    receiptItems.clear();
    payerId = null;
    taxPercent = 10;
    taxFixed = null;
    servicePercent = 5;
    serviceFixed = null;
    discount = 0;
    shipping = 0;
    receiptTotal = null;
    billId = DateTime.now().microsecondsSinceEpoch.toString();
    notifyListeners();
  }

  void loadHistory(List<HistoryEntry> list) {
    history
      ..clear()
      ..addAll(list);
    notifyListeners();
  }

  void saveToHistory() {
    if (people.isEmpty) return;
    final e = HistoryEntry(
      id: billId,
      title: people.map((p) => p.name).join(', '),
      date: DateTime.now(),
      total: total,
      count: people.length,
      payer: payer?.name,
      taxPercent: taxPercent,
      servicePercent: servicePercent,
      taxIsAmount: taxFixed != null,
      serviceIsAmount: serviceFixed != null,
      people: [
        for (final p in people)
          () {
            final b = breakdownOf(p);
            return HistoryPerson(
              name: p.name,
              isPayer: p.id == payerId,
              paid: p.paid,
              items: [
                for (final i in p.items) HistoryItem(i.name, i.qty, i.price)
              ],
              discount: b.discount,
              tax: b.tax,
              service: b.service,
              shipping: b.shipping,
              total: b.total,
            );
          }()
      ],
    );
    final i = history.indexWhere((h) => h.id == billId);
    if (i >= 0) {
      history[i] = HistoryEntry(
        id: e.id,
        title: e.title,
        date: history[i].date, // tanggal asli dipertahankan
        total: e.total,
        count: e.count,
        payer: e.payer,
        taxPercent: e.taxPercent,
        servicePercent: e.servicePercent,
        taxIsAmount: e.taxIsAmount,
        serviceIsAmount: e.serviceIsAmount,
        people: e.people,
      );
    } else {
      history.insert(0, e);
    }
    onHistoryChanged?.call(List.unmodifiable(history));
    notifyListeners();
  }

  void removeHistory(String id) {
    history.removeWhere((h) => h.id == id);
    onHistoryChanged?.call(List.unmodifiable(history));
    notifyListeners();
  }

  /// Mengembalikan riwayat yang telanjur dihapus (untuk tombol "Urungkan").
  void restoreHistory(HistoryEntry e, int index) {
    if (history.any((h) => h.id == e.id)) return;
    final i = index < 0 ? 0 : (index > history.length ? history.length : index);
    history.insert(i, e);
    onHistoryChanged?.call(List.unmodifiable(history));
    notifyListeners();
  }

  // ---- draft ----
  /// Ada pekerjaan yang belum selesai (peserta atau menu struk sudah diisi).
  bool get hasDraft => people.isNotEmpty || receiptItems.isNotEmpty;

  Map<String, dynamic> toDraftJson() => {
        'v': 1,
        'billId': billId,
        'payerId': payerId,
        'taxPercent': taxPercent,
        'taxFixed': taxFixed,
        'servicePercent': servicePercent,
        'serviceFixed': serviceFixed,
        'discount': discount,
        'shipping': shipping,
        'receiptTotal': receiptTotal,
        'receiptItems': [for (final i in receiptItems) _itemJson(i)],
        'people': [
          for (final p in people)
            {
              'id': p.id,
              'name': p.name,
              'paid': p.paid,
              'items': [for (final i in p.items) _itemJson(i)],
            }
        ],
      };

  static Map<String, dynamic> _itemJson(OrderItem i) => {
        'id': i.id,
        'name': i.name,
        'qty': i.qty,
        'price': i.price,
        'sourceId': i.sourceId,
        'groupId': i.groupId,
      };

  static OrderItem _itemFromJson(Map<String, dynamic> m) => OrderItem(
        id: m['id'] as String?,
        name: m['name'] as String? ?? '',
        qty: (m['qty'] as int?) ?? 1,
        price: (m['price'] as int?) ?? 0,
        sourceId: m['sourceId'] as String?,
        groupId: m['groupId'] as String?,
      );

  void loadDraft(Map<String, dynamic> m) {
    people.clear();
    receiptItems.clear();
    billId = m['billId'] as String? ??
        DateTime.now().microsecondsSinceEpoch.toString();
    taxPercent = _pct((m['taxPercent'] as int?) ?? 0);
    taxFixed = m['taxFixed'] as int?;
    servicePercent = _pct((m['servicePercent'] as int?) ?? 0);
    serviceFixed = m['serviceFixed'] as int?;
    discount = (m['discount'] as int?) ?? 0;
    shipping = (m['shipping'] as int?) ?? 0;
    receiptTotal = m['receiptTotal'] as int?;
    for (final raw in (m['receiptItems'] as List? ?? const [])) {
      receiptItems.add(_itemFromJson(raw as Map<String, dynamic>));
    }
    for (final raw in (m['people'] as List? ?? const [])) {
      final pm = raw as Map<String, dynamic>;
      final p = Person(pm['name'] as String? ?? '', id: pm['id'] as String?);
      p.paid = pm['paid'] as bool? ?? false;
      for (final it in (pm['items'] as List? ?? const [])) {
        p.items.add(_itemFromJson(it as Map<String, dynamic>));
      }
      people.add(p);
    }
    payerId = m['payerId'] as String?;
    if (payerId != null && personById(payerId!) == null) {
      payerId = people.isEmpty ? null : people.first.id;
    } else if (payerId == null && people.isNotEmpty) {
      payerId = people.first.id;
    }
    notifyListeners();
  }

  String shareText() {
    final py = payer;
    final b = StringBuffer(
        'Split The Bill\nTotal ${rp(total)}, ditalangi ${py?.name ?? '-'}\n\n');
    for (final p in people) {
      if (p.id == payerId) continue;
      b.writeln(
          '• ${p.name}: ${rp(breakdownOf(p).total)}${p.paid ? ' (lunas)' : ''}');
    }
    b.write('\nTransfer ke ${py?.name ?? '-'} ya!');
    return b.toString();
  }
}

final bill = BillController();
