import 'package:flutter_test/flutter_test.dart';
import 'package:patungan/split_engine.dart';

void main() {
  test('dua orang, satu item masing-masing', () {
    final r = splitBill(
      items: [
        Item('A', 50000, ['Ani']),
        Item('B', 50000, ['Budi'])
      ],
      service: 10000,
      tax: 10000,
      discount: 0,
      shipping: 0,
    );
    expect(r['Ani']!.total, 60000);
    expect(r['Budi']!.total, 60000);
  });

  test('total semua orang sama dengan total struk', () {
    final r = splitBill(
      items: [
        Item('Kopi', 25000, ['Ani']),
        Item('Nasi', 30000, ['Budi']),
        Item('Snack', 20000, ['Ani', 'Budi', 'Cici']),
      ],
      service: 3750,
      tax: 7875,
      discount: 5000,
      shipping: 10000,
    );
    final sum = r.values.fold(0, (a, p) => a + p.total);
    expect(sum, 75000 + 3750 + 7875 - 5000 + 10000);
  });

  test('allocate tidak menghasilkan selisih rupiah', () {
    expect(allocate(100, [1, 1, 1]).fold(0, (a, b) => a + b), 100);
  });

  test('rincian item per orang tercatat', () {
    final r = splitBill(
      items: [
        Item('Kopi', 25000, ['Ani']),
        Item('Snack', 20000, ['Ani', 'Budi']),
      ],
      service: 0,
      tax: 0,
      discount: 0,
      shipping: 0,
    );
    expect(r['Ani']!.lines.length, 2);
    expect(r['Budi']!.lines.single.value, 10000);
  });
}
