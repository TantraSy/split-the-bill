class OrderItem {
  static int _seq = 0;
  final String id;
  String name;
  int qty;
  int price; // harga satuan
  /// Id baris struk asal item ini (null = diketik manual).
  final String? sourceId;

  /// Penanda satu porsi yang dibagi ke beberapa orang.
  /// Semua item dengan `groupId` sama berasal dari porsi yang sama.
  final String? groupId;

  OrderItem({
    String? id,
    required this.name,
    this.qty = 1,
    required this.price,
    this.sourceId,
    this.groupId,
  }) : id = id ?? _newId();

  static String _newId() =>
      'i${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  int get total => qty * price;
}

class Person {
  static int _seq = 0;
  final String id;
  String name;
  final List<OrderItem> items = [];
  bool paid = false;

  Person(this.name, {String? id}) : id = id ?? _newId();

  static String _newId() =>
      'p${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  int get subtotal => items.fold(0, (s, e) => s + e.total);
}

class Breakdown {
  final int order, discount, tax, service, shipping;
  const Breakdown(
      this.order, this.discount, this.tax, this.service, this.shipping);
  int get total => order - discount + tax + service + shipping;
}

class HistoryItem {
  final String name;
  final int qty, price;
  const HistoryItem(this.name, this.qty, this.price);
  int get total => qty * price;

  Map<String, dynamic> toJson() => {'n': name, 'q': qty, 'p': price};
  factory HistoryItem.fromJson(Map<String, dynamic> m) =>
      HistoryItem(m['n'] as String, m['q'] as int, m['p'] as int);
}

/// Rincian satu orang pada sebuah riwayat.
class HistoryPerson {
  final String name;
  final bool isPayer, paid;
  final List<HistoryItem> items;
  final int discount, tax, service, shipping, total;
  const HistoryPerson({
    required this.name,
    required this.isPayer,
    required this.paid,
    required this.items,
    required this.discount,
    required this.tax,
    required this.service,
    required this.shipping,
    required this.total,
  });

  int get order => items.fold(0, (s, i) => s + i.total);

  Map<String, dynamic> toJson() => {
        'name': name,
        'isPayer': isPayer,
        'paid': paid,
        'items': [for (final i in items) i.toJson()],
        'discount': discount,
        'tax': tax,
        'service': service,
        'shipping': shipping,
        'total': total,
      };

  factory HistoryPerson.fromJson(Map<String, dynamic> m) => HistoryPerson(
        name: m['name'] as String,
        isPayer: m['isPayer'] as bool? ?? false,
        paid: m['paid'] as bool? ?? false,
        items: [
          for (final i in (m['items'] as List? ?? []))
            HistoryItem.fromJson(i as Map<String, dynamic>)
        ],
        discount: m['discount'] as int? ?? 0,
        tax: m['tax'] as int? ?? 0,
        service: m['service'] as int? ?? 0,
        shipping: m['shipping'] as int? ?? 0,
        total: m['total'] as int? ?? 0,
      );
}

class HistoryEntry {
  final String id;
  final String title;
  final DateTime date;
  final int total;
  final int count;
  final String? payer;
  final int taxPercent, servicePercent;

  /// true bila pajak/layanan disimpan sebagai nominal dari struk, bukan persen.
  final bool taxIsAmount, serviceIsAmount;
  final List<HistoryPerson> people; // kosong untuk riwayat lama
  const HistoryEntry({
    required this.id,
    required this.title,
    required this.date,
    required this.total,
    required this.count,
    this.payer,
    this.taxPercent = 0,
    this.servicePercent = 0,
    this.taxIsAmount = false,
    this.serviceIsAmount = false,
    this.people = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'total': total,
        'count': count,
        'payer': payer,
        'taxPercent': taxPercent,
        'servicePercent': servicePercent,
        'taxIsAmount': taxIsAmount,
        'serviceIsAmount': serviceIsAmount,
        'people': [for (final p in people) p.toJson()],
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> m) => HistoryEntry(
        id: m['id'] as String,
        title: m['title'] as String,
        date: DateTime.parse(m['date'] as String),
        total: m['total'] as int,
        count: m['count'] as int,
        payer: m['payer'] as String?,
        taxPercent: m['taxPercent'] as int? ?? 0,
        servicePercent: m['servicePercent'] as int? ?? 0,
        taxIsAmount: m['taxIsAmount'] as bool? ?? false,
        serviceIsAmount: m['serviceIsAmount'] as bool? ?? false,
        people: [
          for (final p in (m['people'] as List? ?? []))
            HistoryPerson.fromJson(p as Map<String, dynamic>)
        ],
      );
}

/// Hasil OCR struk. Sambungkan fitur OCR yang sudah ada ke tipe ini.
class ScannedReceipt {
  final List<OrderItem> items;
  final int? taxPercent;
  final int? servicePercent;

  /// Nominal pajak/layanan yang tercetak di struk (tanpa tanda %).
  final int? taxAmount;
  final int? serviceAmount;
  final int discount; // potongan total (Rp)
  final int? receiptTotal; // total yang tercetak di struk, untuk pengecekan
  const ScannedReceipt({
    required this.items,
    this.taxPercent,
    this.servicePercent,
    this.taxAmount,
    this.serviceAmount,
    this.discount = 0,
    this.receiptTotal,
  });
}

String rp(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}Rp\u00A0$b';
}

const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des'
];
String tgl(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';
