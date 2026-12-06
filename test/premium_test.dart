import 'package:flutter_test/flutter_test.dart';
import 'package:patungan/ads.dart';
import 'package:patungan/controller.dart';
import 'package:patungan/models.dart';
import 'package:patungan/premium.dart';

void main() {
  setUp(() {
    bill.reset();
    premium.reset();
    ads.reset();
  });

  test('menuCount menghitung baris menu, bukan qty atau jumlah orang', () {
    final lines = [
      for (var i = 0; i < 8; i++)
        OrderItem(name: 'Menu $i', qty: 2, price: 1000),
    ];
    bill.setReceipt(ScannedReceipt(items: lines));
    expect(bill.menuCount, 8);

    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addItem(bill.people.first.id, 'Manual', 5, 2000);
    expect(bill.menuCount, 9);

    // Satu item manual yang dibagi ke dua orang tetap satu menu.
    final manual = bill.people.first.items.single;
    bill.shareItem(
      bill.people.first.id,
      manual.id,
      [for (final p in bill.people) p.id],
    );
    expect(bill.menuCount, 9);
  });

  test('helper batas gratis memakai batas 8 baris menu', () {
    expect(isOverFreeMenuLimit(8, premium: false), false);
    expect(isOverFreeMenuLimit(9, premium: false), true);
    expect(isOverFreeMenuLimit(9, premium: true), false);

    expect(canAddMenuItem(7, premium: false), true);
    expect(canAddMenuItem(8, premium: false), false);
    expect(canAddMenuItem(8, premium: true), true);

    expect(receiptLimitMessage(9), contains('9 item'));
    expect(receiptLimitMessage(9), contains('maksimal 8 item'));
    expect(manualLimitMessage(), contains('maksimal menginput 8 menu'));
  });

  test('status Premium dev bisa diaktifkan dan direset', () {
    expect(premium.isPremium, false);

    premium.debugSetPlan(Plan.monthly);
    expect(premium.isPremium, true);
    expect(premium.plan, Plan.monthly);
    expect(premium.daysLeft, greaterThan(0));

    premium.debugSetPlan(Plan.lifetime);
    expect(premium.isPremium, true);
    expect(premium.expiresAt, isNull);

    premium.reset();
    expect(premium.isPremium, false);
    expect(premium.plan, Plan.free);
  });

  test('iklan hanya sekali per tagihan dan tidak untuk Premium', () {
    expect(ads.shouldShow('tagihan-1', premiumUser: false), true);
    ads.markShown('tagihan-1');
    expect(ads.shouldShow('tagihan-1', premiumUser: false), false);

    expect(ads.shouldShow('tagihan-2', premiumUser: false), true);
    expect(ads.shouldShow('tagihan-3', premiumUser: true), false);
  });
}
