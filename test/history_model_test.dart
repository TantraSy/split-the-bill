import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:patungan/models.dart';

void main() {
  test('HistoryEntry bisa disimpan dan dibaca kembali', () {
    final e = HistoryEntry(
      id: 'h1',
      title: 'Makan siang',
      date: DateTime(2026, 11, 11, 12, 30),
      total: 32200,
      count: 1,
      payer: 'Andi',
      taxPercent: 10,
      servicePercent: 5,
      taxIsAmount: true,
      serviceIsAmount: true,
      people: const [
        HistoryPerson(
          name: 'Andi',
          isPayer: true,
          paid: true,
          items: [HistoryItem('Nasi Goreng', 1, 28000)],
          discount: 0,
          tax: 2800,
          service: 1400,
          shipping: 0,
          total: 32200,
        ),
      ],
    );

    final teks = jsonEncode(e.toJson());
    final back =
        HistoryEntry.fromJson(jsonDecode(teks) as Map<String, dynamic>);

    expect(back.id, 'h1');
    expect(back.title, 'Makan siang');
    expect(back.date, e.date);
    expect(back.total, 32200);
    expect(back.payer, 'Andi');
    expect(back.people.length, 1);
    expect(back.people.first.items.first.name, 'Nasi Goreng');
    expect(back.people.first.total, 32200);
    expect(back.taxIsAmount, true);
    expect(back.serviceIsAmount, true);
  });

  test('Catatan lama tanpa field baru tetap terbaca', () {
    final lama = {
      'id': 'h0',
      'title': 'Lama',
      'date': '2026-01-01T10:00:00.000',
      'total': 50000,
      'count': 2,
    };
    final e = HistoryEntry.fromJson(lama);
    expect(e.people, isEmpty);
    expect(e.taxPercent, 0);
    expect(e.payer, isNull);
  });
}
