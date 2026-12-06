import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patungan/ads.dart';
import 'package:patungan/controller.dart';
import 'package:patungan/home.dart';
import 'package:patungan/models.dart';
import 'package:patungan/participants.dart';
import 'package:patungan/paywall.dart';
import 'package:patungan/premium.dart';
import 'package:patungan/result.dart';
import 'package:patungan/tax.dart';

void main() {
  setUp(() {
    bill.reset();
    premium.reset();
    ads.reset();
  });

  testWidgets('tab Profil bisa dibuka dari navigasi bawah', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));

    expect(find.text('Apa pesanan\nkalian hari ini?'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Akun, paket, dan pengaturan aplikasi.'), findsOneWidget);
    expect(find.text('Paket Gratis'), findsOneWidget);
  });

  testWidgets('banner batas 8 menu muncul dan menahan tombol Lanjut',
      (tester) async {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.setReceipt(ScannedReceipt(
      items: [
        for (var i = 0; i < 9; i++)
          OrderItem(name: 'Menu $i', qty: 1, price: 1000),
      ],
    ));

    await tester.pumpWidget(const MaterialApp(home: ParticipantsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Batas paket Gratis'), findsOneWidget);
    expect(find.textContaining('maksimal 8 item'), findsWidgets);

    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    expect(find.textContaining('maksimal 8 item'), findsWidgets);
  });

  testWidgets('paywall menampilkan tiga pilihan paket', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PaywallScreen(reason: 'Uji paywall'),
    ));

    expect(find.text('Bulanan'), findsOneWidget);
    expect(find.text('Tahunan'), findsOneWidget);
    expect(find.text('Lifetime'), findsOneWidget);
    expect(find.text('Paling hemat'), findsOneWidget);
  });

  testWidgets('pengguna gratis diarahkan ke paywall saat mau share',
      (tester) async {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addItem(bill.people.first.id, 'Kopi', 1, 20000);

    await tester.pumpWidget(const MaterialApp(home: ResultScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bagikan Hasil'));
    await tester.pumpAndSettle();

    expect(find.text('Split The Bill Premium'), findsOneWidget);
    expect(premium.isPremium, false);
  });

  testWidgets('iklan muncul sebelum lanjut dari langkah 2 ke langkah 3',
      (tester) async {
    bill.addPerson('Ani');
    bill.addPerson('Budi');
    bill.addItem(bill.people.first.id, 'Kopi', 1, 20000);

    await tester.pumpWidget(const MaterialApp(home: TaxScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Iklan'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Hasil Patungan'), findsOneWidget);
  });
}
