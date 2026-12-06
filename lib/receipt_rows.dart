import 'models.dart';

/// Parser baris teks struk (hasil OCR) menjadi menu + biaya.
/// Dipisah dari `scan_flow.dart` supaya bisa diuji tanpa plugin kamera/ML Kit.

final _skip = RegExp(
  r'\b(sub\s*total|total|pajak|tax|ppn|pb1|service|servis|svc|layanan|tunai|cash|kembali|change|bayar|payment|kartu|debit|qris|kasir|tanggal|date|meja|table|struk|invoice|npwp|telp|phone|harga\s*jual|hemat|terima|kasih|konsumen|call|sms|email|www|promo|info|saldo|poin|point)\b',
  caseSensitive: false,
);

final _tax = RegExp(r'pajak|tax|ppn|pb1', caseSensitive: false);
final _svc = RegExp(r'service|servis|svc|layanan', caseSensitive: false);
final _disc = RegExp(r'diskon|discount|potongan', caseSensitive: false);
// Potongan harga di struk ritel: angka dalam kurung "(5.200)" atau baris "VC ...".
final _neg = RegExp(
  r'[\(\[]\s*(?:rp\.?\s*)?\d[\d.,\s]*[\)\]]|(?:^|[:=])\s*[-–]\s*\d',
  caseSensitive: false,
);
final _vc = RegExp(r'^\s*v/?c\b', caseSensitive: false);

// Pola qty/harga yang muncul setelah nama barang, mis. "5x @ 3.100 15.500".
final _qtyAtLine = RegExp(
  r'^(.+?)\s+(\d{1,3})\s*[xX×]\s*(?:@\s*(?:rp\.?\s*)?|rp\.?\s*)(\d{1,9})\s+(\d{1,9})\)?\s*$',
  caseSensitive: false,
);
final _qtyUnitTotalLine = RegExp(
  r'^(.+?)\s+(\d{1,3})\s*[xX×]\s+(\d{1,9})\s+(\d{1,9})\)?\s*$',
  caseSensitive: false,
);
final _atPriceLine = RegExp(
  r'^(.+?)\s+(?:@\s*(?:rp\.?\s*)?|rp\.?\s*)(\d{1,9})\s+(\d{1,9})\)?\s*$',
  caseSensitive: false,
);
final _qtyTotalLine = RegExp(
  r'^(.+?)\s+(\d{1,3})\s*[xX×]\s*(\d{1,9})\)?\s*$',
  caseSensitive: false,
);

/// Merapikan teks OCR: "8, 500" -> "8500", "2x15000" -> "2 15000".
String _normalize(String s) {
  var r = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  for (var i = 0; i < 3; i++) {
    r = r.replaceAllMapped(
        RegExp(r'(\d)\s*[.,]\s*(\d{3})(?!\d)'), (m) => '${m[1]}${m[2]}');
  }
  r = r.replaceAllMapped(
      RegExp(r'(\d)\s*[xX@]\s*(\d)'), (m) => '${m[1]} ${m[2]}');
  // "2x Nasi Goreng" -> "2 Nasi Goreng" agar jumlah porsi ikut terbaca.
  r = r.replaceAllMapped(
      RegExp(r'(\d)\s*[xX@]\s*(?=[A-Za-z])'), (m) => '${m[1]} ');
  return r.replaceAll(RegExp(r'\s+'), ' ').trim();
}

int? _lastNumber(String row) {
  final m = RegExp(r'(\d+)\)?\s*$').firstMatch(row);
  return m == null ? null : int.tryParse(m.group(1)!);
}

ScannedReceipt parseReceiptRows(List<String> rows) {
  final items = <OrderItem>[];
  int? taxPercent, servicePercent, taxAmount, serviceAmount, receiptTotal;
  var discount = 0;

  for (final raw in rows) {
    final row = _normalize(raw);
    if (row.isEmpty) continue;
    final low = row.toLowerCase();
    final last = _lastNumber(row);

    // 1. Persentase pajak/layanan, mis. "PB1 10% 8.925".
    final pct = RegExp(r'(\d{1,2})\s*%').firstMatch(row);
    if (pct != null) {
      final v = int.parse(pct.group(1)!);
      if (_tax.hasMatch(low)) taxPercent ??= v;
      if (_svc.hasMatch(low)) servicePercent ??= v;
    }

    // 2. Baris total: angka setelahnya adalah pembayaran/kembalian.
    final isTaxOrSvc = _tax.hasMatch(low) || _svc.hasMatch(low);
    if (RegExp(r'^\W*total\b').hasMatch(low) && !isTaxOrSvc) {
      if (last != null && last >= 500) {
        receiptTotal ??= last;
        break;
      }
      continue; // "TOTAL ITEM 2" bukan total belanja
    }

    // 3. Diskon/potongan (termasuk "(5.200)" dan baris voucher "VC ...").
    if (_disc.hasMatch(low) || _neg.hasMatch(row) || _vc.hasMatch(row)) {
      if (last != null && last >= 500) discount += last;
      continue;
    }

    // 4. Pajak/layanan dalam bentuk nominal tanpa tanda %.
    if (isTaxOrSvc && last != null && last >= 500) {
      if (_tax.hasMatch(low) && !_svc.hasMatch(low)) {
        taxAmount ??= last;
      } else {
        serviceAmount ??= last;
      }
      continue;
    }

    // 5. Baris non-item lain (header toko, pembayaran, tanggal, dll).
    if (_skip.hasMatch(row)) continue;

    final item = _parseItem(row);
    if (item != null) items.add(item);
  }

  return ScannedReceipt(
    items: items,
    taxPercent: taxPercent,
    servicePercent: servicePercent,
    taxAmount: taxAmount,
    serviceAmount: serviceAmount,
    discount: discount,
    receiptTotal: receiptTotal,
  );
}

/// Format umum struk ritel: NAMA  QTY  HARGA-SATUAN  TOTAL-BARIS.
///
/// Varian yang didukung:
/// - `NAMA 5x @ 3.100 15.500` (qty dan harga satuan setelah nama)
/// - `NAMA 2x 3.500 7.000` (qty setelah nama, tanpa @)
/// - `NAMA @ 11.500 11.500` (qty 1 dengan harga satuan)
/// - `NAMA 5 3.100 15.500` (format ritel biasa)
/// - `2x NAMA 60.000` (qty di depan nama)
OrderItem? _parseItem(String raw) {
  final row = raw.replaceFirst(RegExp(r'^\s*\d{1,3}\s*[.)]\s*'), '').trim();
  if (row.isEmpty) return null;

  // NAMA 5x @ 3.100 15.500
  final qtyAt = _qtyAtLine.firstMatch(row);
  if (qtyAt != null) {
    return _itemFrom(
      qtyAt.group(1)!,
      int.parse(qtyAt.group(2)!),
      int.parse(qtyAt.group(4)!),
      unit: int.parse(qtyAt.group(3)!),
    );
  }

  // NAMA 5x 3.100 15.500
  final qtyUnitTotal = _qtyUnitTotalLine.firstMatch(row);
  if (qtyUnitTotal != null) {
    return _itemFrom(
      qtyUnitTotal.group(1)!,
      int.parse(qtyUnitTotal.group(2)!),
      int.parse(qtyUnitTotal.group(4)!),
      unit: int.parse(qtyUnitTotal.group(3)!),
    );
  }

  // NAMA @ 11.500 11.500
  final atPrice = _atPriceLine.firstMatch(row);
  if (atPrice != null) {
    return _itemFrom(
      atPrice.group(1)!,
      1,
      int.parse(atPrice.group(3)!),
      unit: int.parse(atPrice.group(2)!),
    );
  }

  // NAMA 5x 15.500 (harga satuan diturunkan dari total)
  final qtyTotal = _qtyTotalLine.firstMatch(row);
  if (qtyTotal != null) {
    return _itemFrom(
      qtyTotal.group(1)!,
      int.parse(qtyTotal.group(2)!),
      int.parse(qtyTotal.group(3)!),
    );
  }

  final t = row.split(' ');
  final nums = <int>[];
  var end = t.length;
  while (end > 0 && RegExp(r'^\d{1,9}$').hasMatch(t[end - 1])) {
    nums.insert(0, int.parse(t[end - 1]));
    end--;
  }
  if (nums.isEmpty) return null;
  final name = <String>[...t.sublist(0, end)];
  final n = nums.length;
  int qty = 1;
  int total;
  int? unit;

  if (n >= 3 &&
      nums[n - 3] >= 1 &&
      nums[n - 3] <= 99 &&
      nums[n - 3] * nums[n - 2] == nums[n - 1]) {
    qty = nums[n - 3];
    unit = nums[n - 2];
    total = nums[n - 1];
    name.addAll(nums.sublist(0, n - 3).map((e) => '$e'));
  } else if (n >= 2 &&
      nums[n - 2] >= 1 &&
      nums[n - 2] <= 99 &&
      nums[n - 1] >= 500) {
    qty = nums[n - 2];
    total = nums[n - 1];
    name.addAll(nums.sublist(0, n - 2).map((e) => '$e'));
  } else {
    total = nums[n - 1];
    name.addAll(nums.sublist(0, n - 1).map((e) => '$e'));
    if (name.length > 1 &&
        RegExp(r'^\d{1,2}$').hasMatch(name.first) &&
        RegExp(r'[A-Za-z]').hasMatch(name[1])) {
      qty = int.parse(name.removeAt(0));
    }
  }

  return _itemFrom(name.join(' '), qty, total, unit: unit);
}

OrderItem? _itemFrom(String rawName, int qty, int total, {int? unit}) {
  if (total < 500 || qty < 1) return null;

  var label = rawName
      .replaceAll(RegExp(r'\bRp\.?\s*$', caseSensitive: false), '')
      .replaceAll(RegExp(r'[^\w\s&\-\./()]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (label.length < 2 || !RegExp(r'[A-Za-z]{2}').hasMatch(label)) return null;
  label = label.toLowerCase().replaceAllMapped(
      RegExp(r'(^|[\s/\-])([a-z])'), (m) => '${m[1]}${m[2]!.toUpperCase()}');

  // Pakai harga satuan dari struk bila cocok dengan total baris.
  final derived = (total / qty).round();
  final price =
      unit != null && unit > 0 && unit * qty == total ? unit : derived;
  return OrderItem(name: label, qty: qty, price: price);
}
