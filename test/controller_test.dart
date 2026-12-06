import 'package:flutter_test/flutter_test.dart';
import 'package:patungan/controller.dart';
import 'package:patungan/models.dart';

void main() {
  setUp(bill.reset);

  int sumBreakdowns() =>
      bill.people.fold(0, (s, p) => s + bill.breakdownOf(p).total);

  test('rincian semua orang selalu berjumlah tepat sama dengan total', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addPerson('Cici');
    bill.addItem(bill.people[0].id, 'Kopi', 1, 25000);
    bill.addItem(bill.people[1].id, 'Nasi', 2, 30000);
    bill.addItem(bill.people[2].id, 'Snack', 3, 12000);
    bill.setTax(11);
    bill.setService(7);
    bill.setDiscount(5000);
    bill.setShipping(10000);

    expect(bill.subtotal, 25000 + 60000 + 36000);
    expect(sumBreakdowns(), bill.total);
  });

  test('penalang menanggung sisa pembulatan, bukan orang lain', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addPerson('Cici');
    bill.addItem(bill.people[0].id, 'A', 1, 3333);
    bill.addItem(bill.people[1].id, 'B', 1, 3333);
    bill.addItem(bill.people[2].id, 'C', 1, 3334);
    bill.setTax(11);
    bill.setService(0);
    bill.setDiscount(0);
    bill.setShipping(0);

    final payer = bill.payerId;
    expect(
        bill.breakdownOf(bill.people.first).total,
        bill.total -
            bill.breakdownOf(bill.people[1]).total -
            bill.breakdownOf(bill.people[2]).total);
    expect(bill.people.first.id, payer);
  });

  test('diskon tidak pernah melebihi subtotal', () {
    bill.addPerson('Ani');
    bill.addItem(bill.people.single.id, 'Kopi', 1, 10000);
    bill.setDiscount(50000);
    bill.setTax(0);
    bill.setService(0);
    bill.setShipping(0);

    expect(bill.discountAmount, 10000);
    expect(bill.total, 0);
    expect(sumBreakdowns(), 0);
  });

  test('porsi struk dibatasi sisa dan kembali saat pesanan dihapus', () {
    final kopi = OrderItem(name: 'Kopi', qty: 2, price: 5000);
    bill.addPerson('Ani');
    bill.setReceipt(ScannedReceipt(items: [kopi]));

    expect(bill.remainingOf(kopi), 2);
    bill.assignReceiptItem(bill.people.single.id, kopi);
    expect(bill.remainingOf(kopi), 1);

    // Meminta 5 porsi hanya mengambil sisa 1 porsi.
    bill.assignReceiptItem(bill.people.single.id, kopi, qty: 5);
    expect(bill.remainingOf(kopi), 0);
    expect(bill.people.single.items.single.qty, 2);

    bill.removeItem(bill.people.single.id, bill.people.single.items.single.id);
    expect(bill.remainingOf(kopi), 2);
  });

  test('jumlah baris struk tidak bisa dikurangi di bawah yang sudah dibagi',
      () {
    final kopi = OrderItem(name: 'Kopi', qty: 2, price: 5000);
    bill.addPerson('Ani');
    bill.setReceipt(ScannedReceipt(items: [kopi]));
    bill.assignReceiptItem(bill.people.single.id, kopi, qty: 2);

    bill.updateReceiptLine(kopi.id, 'Kopi Susu', 1, 6000);
    expect(kopi.qty, 2); // dikunci di 2 karena sudah dibagi 2
    expect(kopi.name, 'Kopi Susu');
    expect(bill.people.single.items.single.price, 6000);
  });

  test('scan tanpa pajak/layanan tidak menambah biaya', () {
    final kopi = OrderItem(name: 'Kopi', price: 20000);
    bill.addPerson('Ani');
    bill.setReceipt(ScannedReceipt(items: [kopi]));

    // Item struk baru masuk hitungan setelah dibagikan ke peserta.
    expect(bill.total, 0);
    bill.assignReceiptItem(bill.people.single.id, kopi);

    expect(bill.taxPercent, 0);
    expect(bill.servicePercent, 0);
    expect(bill.total, 20000);

    bill.setTax(10);
    bill.setService(5);
    expect(bill.total, 20000 + 2000 + 1000);
  });

  test('pajak/layanan nominal dari struk dipakai persis', () {
    final kopi = OrderItem(name: 'Kopi', price: 25000);
    bill.addPerson('Ani');
    bill.setReceipt(ScannedReceipt(
      items: [kopi],
      taxAmount: 2775,
      serviceAmount: 1250,
    ));
    bill.assignReceiptItem(bill.people.single.id, kopi);

    expect(bill.taxAmount, 2775);
    expect(bill.serviceAmount, 1250);
    expect(bill.total, 25000 + 2775 + 1250);

    // Memilih persen lagi membuang nominal struk.
    bill.setTax(10);
    expect(bill.taxFixed, isNull);
    expect(bill.taxAmount, 2500);
  });

  test('cek total struk ikut menghitung pajak dan layanan', () {
    bill.addPerson('Ani');
    final a = OrderItem(name: 'Kopi', qty: 1, price: 25000);
    final b = OrderItem(name: 'Nasi', qty: 2, price: 30000);
    bill.setReceipt(ScannedReceipt(
      items: [a, b],
      serviceAmount: 4250,
      taxAmount: 8925,
      discount: 5000,
      receiptTotal: 93175,
    ));

    expect(bill.receiptItemsSum, 85000);
    expect(bill.receiptExpectedTotal, 93175);
  });

  test('persen pajak/layanan dihitung dari subtotal setelah diskon', () {
    bill.addPerson('Ani');
    final a = OrderItem(name: 'Kopi', price: 85000);
    bill.setReceipt(ScannedReceipt(
      items: [a],
      taxPercent: 10,
      servicePercent: 5,
      discount: 5000,
      receiptTotal: 92000,
    ));

    expect(bill.receiptExpectedTotal, 92000);
  });

  test('satu porsi dibagi beberapa orang tetap berjumlah pas', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addPerson('Cici');
    final pizza = OrderItem(name: 'Pizza', qty: 1, price: 10000);
    bill.setReceipt(ScannedReceipt(items: [pizza]));

    bill.shareReceiptPortion(pizza, [for (final p in bill.people) p.id]);

    final shares = [for (final p in bill.people) p.items.single.price];
    expect(shares.reduce((a, b) => a + b), 10000);
    expect(shares.toSet().length, 2); // 3334, 3333, 3333
    expect(shares.reduce((a, b) => a > b ? a : b), 3334);
    expect(bill.assignedQty(pizza.id), 1);
    expect(bill.remainingOf(pizza), 0);
    expect(bill.subtotal, 10000);
  });

  test('menghapus satu bagian membatalkan seluruh porsi bersama', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    final pizza = OrderItem(name: 'Pizza', qty: 1, price: 9000);
    bill.setReceipt(ScannedReceipt(items: [pizza]));
    bill.shareReceiptPortion(pizza, [for (final p in bill.people) p.id]);

    final first = bill.people.first.items.single;
    bill.removeItem(bill.people.first.id, first.id);

    expect(bill.people.fold(0, (s, p) => s + p.items.length), 0);
    expect(bill.assignedQty(pizza.id), 0);
    expect(bill.remainingOf(pizza), 1);
  });

  test('mengubah harga baris struk membagi ulang porsi bersama', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addPerson('Cici');
    final pizza = OrderItem(name: 'Pizza', qty: 1, price: 18000);
    bill.setReceipt(ScannedReceipt(items: [pizza]));
    bill.shareReceiptPortion(pizza, [for (final p in bill.people) p.id]);

    bill.updateReceiptLine(pizza.id, 'Pizza Besar', 1, 20000);

    final shares = [for (final p in bill.people) p.items.single.price];
    expect(shares.reduce((a, b) => a + b), 20000);
    expect(
        bill.people.every((p) => p.items.single.name == 'Pizza Besar'), true);
  });

  test('item manual bisa dijadikan porsi bersama', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addItem(bill.people.first.id, 'Nasi Campur', 1, 10001);
    final item = bill.people.first.items.single;

    bill.shareItem(
        bill.people.first.id, item.id, [for (final p in bill.people) p.id]);

    expect(bill.people.first.items.single.groupId, isNotNull);
    final shares = [for (final p in bill.people) p.items.single.price];
    expect(shares.reduce((a, b) => a + b), 10001);
    expect(bill.subtotal, 10001);
  });

  test('draft tersimpan dan pulih lengkap', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    final pizza = OrderItem(name: 'Pizza', qty: 2, price: 9000);
    bill.setReceipt(ScannedReceipt(
      items: [pizza],
      taxAmount: 1500,
      serviceAmount: 750,
      discount: 1000,
      receiptTotal: 20000,
    ));
    bill.assignReceiptItem(bill.people.first.id, pizza);
    bill.shareReceiptPortion(pizza, [for (final p in bill.people) p.id]);
    bill.setShipping(5000);
    bill.people[1].paid = true;
    final payer = bill.payerId;
    final json = bill.toDraftJson();

    bill.reset();
    expect(bill.hasDraft, false);

    bill.loadDraft(json);

    expect(bill.people.length, 2);
    expect(bill.people[1].paid, true);
    expect(bill.payerId, payer);
    expect(bill.receiptItems.single.name, 'Pizza');
    expect(bill.taxFixed, 1500);
    expect(bill.serviceFixed, 750);
    expect(bill.discount, 1000);
    expect(bill.shipping, 5000);
    expect(bill.assignedQty(pizza.id), 2);
    expect(bill.remainingOf(pizza), 0);
  });

  test('hapus peserta bisa diurungkan berikut pesanan dan status penalang', () {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    final ani = bill.people.first;
    bill.addItem(ani.id, 'Kopi', 1, 20000);
    final wasPayer = bill.payerId == ani.id;

    bill.removePerson(ani.id);
    expect(bill.people.length, 1);

    bill.restorePerson(ani, 0, wasPayer: wasPayer);
    expect(bill.people.length, 2);
    expect(bill.people.first.id, ani.id);
    expect(bill.people.first.items.single.name, 'Kopi');
    expect(bill.payerId, ani.id);
  });

  test('hapus riwayat bisa diurungkan di posisi semula', () {
    bill.addPerson('Ani');
    bill.addItem(bill.people.single.id, 'Kopi', 1, 20000);
    bill.saveToHistory();
    final e = bill.history.single;

    bill.removeHistory(e.id);
    expect(bill.history, isEmpty);

    bill.restoreHistory(e, 0);
    expect(bill.history.single.id, e.id);
  });
}
