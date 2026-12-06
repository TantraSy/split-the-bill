import 'package:flutter_test/flutter_test.dart';
import 'package:patungan/models.dart';
import 'package:patungan/receipt_rows.dart';

void main() {
  int itemsTotal(ScannedReceipt r) => r.items.fold(0, (s, i) => s + i.total);

  /// Cek: item - diskon + pajak + layanan == total yang tercetak.
  bool consistent(ScannedReceipt r) {
    if (r.receiptTotal == null) return true;
    final base = itemsTotal(r) - r.discount;
    final tax = r.taxAmount ?? (base * (r.taxPercent ?? 0) / 100).round();
    final svc =
        r.serviceAmount ?? (base * (r.servicePercent ?? 0) / 100).round();
    return base + tax + svc == r.receiptTotal;
  }

  test('struk restoran: persen dan nominal pajak/layanan terbaca', () {
    final r = parseReceiptRows([
      'KOPI TUBRUK        25.000',
      '2x Nasi Goreng     60.000',
      'Subtotal           85.000',
      'Service 5%          4.250',
      'PB1 10%             8.925',
      'Diskon             -5.000',
      'TOTAL              93.175',
      'Tunai             100.000',
    ]);

    expect(r.items.length, 2);
    expect(r.items.first.qty, 1);
    expect(r.items.last.qty, 2);
    expect(r.items.last.price, 30000);
    expect(r.servicePercent, 5);
    expect(r.serviceAmount, 4250);
    expect(r.taxPercent, 10);
    expect(r.taxAmount, 8925);
    expect(r.discount, 5000);
    expect(r.receiptTotal, 93175);
    expect(consistent(r), true);
  });

  test('struk Indomaret: pemisah ribuan dengan spasi, header diabaikan', () {
    final r = parseReceiptRows([
      'PT.KING FOOD',
      'NPWP:21.151.107.6-446.001',
      '14. 09. 16- 06:46 2. 0. 31 914115/ALIA MU/01',
      'S/ROTI KRIM KEJU 72G 4 4500 18, 000',
      'CIMORY MIX BERRY 225 1 8500 8, 500',
      'CAFELA EXPRESO 200ML 1 3500 3, 500',
      'FF LOW FAT VAN 225 1 5200 5, 200',
      'PLASTIK SDG 1 1 1',
      'HARGA JUAL : 35, 200',
      'DISKON FRISIAN FLAG : (1, 300)',
      'TOTAL : 33, 900',
      'TUNAI : 40, 000',
      'ANDA HEMAT : 1, 300',
      'CALL 1500580 SMS : 0816 500 580',
    ]);

    expect(r.items.map((i) => i.total), [18000, 8500, 3500, 5200]);
    expect(r.items.first.qty, 4);
    expect(r.items.first.price, 4500);
    expect(r.discount, 1300);
    expect(r.receiptTotal, 33900);
    expect(consistent(r), true);
  });

  test('voucher setelah TOTAL adalah pembayaran, bukan item', () {
    final r = parseReceiptRows([
      '31.12.24-13:04/3.0.22/TYSA-45358/SITI /02',
      'CHITATO SAPI PGG 120 1 18700 18,700',
      'STT FRENCH FRIES 130 1 18300 18,300',
      'LE MINERALE 1500ML 1 6500 6,500',
      'LUWAK WHT ORGL 220ML 1 7700 7,700',
      'MENTOS MINT ROLL 37G 1 4700 4,700',
      'ETERNALPLUS BTL 500 1 9900 9,900',
      'HARGA JUAL : 65,800',
      'TOTAL : 65,800',
      'VOUCHER : 50,300',
      'TUNAI : 15,500',
    ]);

    expect(r.items.length, 6);
    expect(r.receiptTotal, 65800);
    expect(r.discount, 0);
    expect(consistent(r), true);
  });

  test('banyak potongan VC dalam kurung dijumlahkan, bukan jadi item', () {
    final r = parseReceiptRows([
      'NUTRI PDG.SUSU MG170 1 13500 13,500',
      'KANZLR BAKSO HOT 55G 2 9000 18,000',
      'FIESTA BKSO AY BBQ60 2 8600 17,200',
      'VC CHAROEN POKPH : (5,200)',
      'GILLETTE SMPLY VNS2S 2 20900 41,800',
      'SC.BRITE SBT.JRG M60 1 8000 8,000',
      'VC 3M INDONESIA : (700)',
      'HUKI/B DOT.SILICON L 1 16500 16,500',
      'VC IKA PHARMINDO : (16,500)',
      'INDOMARET AIR MIN600 1 2800 2,800',
      'DISKON : (2,800)',
    ]);

    expect(r.items.length, 7);
    expect(r.discount, 5200 + 700 + 16500 + 2800);
  });

  test('pajak dan layanan nominal tanpa tanda persen tidak hilang', () {
    final r = parseReceiptRows([
      'KOPI SUSU 25.000',
      'PAJAK 2.775',
      'SERVICE 1.250',
      'TOTAL 29.025',
    ]);

    expect(r.items.length, 1);
    expect(r.taxPercent, isNull);
    expect(r.taxAmount, 2775);
    expect(r.serviceAmount, 1250);
    expect(r.receiptTotal, 29025);
    expect(consistent(r), true);
  });

  test('"TOTAL PAJAK" tidak dianggap total belanja', () {
    final r = parseReceiptRows([
      'KOPI 25.000',
      'TOTAL PAJAK 2.775',
      'TOTAL 27.775',
    ]);

    expect(r.items.length, 1);
    expect(r.taxAmount, 2775);
    expect(r.receiptTotal, 27775);
    expect(consistent(r), true);
  });

  test('angka dalam nama menu tidak dianggap diskon', () {
    final r = parseReceiptRows([
      'ES TEH (500ML) 5.000',
    ]);

    expect(r.items.length, 1);
    expect(r.items.single.name.toLowerCase(), contains('es teh'));
    expect(r.discount, 0);
  });

  test('baris TOTAL tanpa nominal tidak menghentikan pembacaan', () {
    final r = parseReceiptRows([
      'KOPI 25.000',
      'TOTAL ITEM 2',
      'ROTI 10.000',
      'TOTAL 35.000',
    ]);

    expect(r.items.length, 2);
    expect(r.receiptTotal, 35000);
  });

  test('qty setelah nama dan harga satuan @ terbaca', () {
    final r = parseReceiptRows([
      'INDOMARET',
      '13-11-2026 16:45:12',
      '1. INDOMIE GORENG SPESIAL 5x @ 3.100 15.500',
      '2. AQUA AIR MINERAL 600ML 2x @ 3.500 7.000',
      '3. CHITATO SAPI PANGGANG 68G @ 11.500 11.500',
      '4. ULTRA MILK COKELAT 250ML 2x @ 7.200 14.400',
      '5. CADBURY DAIRY MILK 62G @ 16.900 16.900',
      '6. POCARI SWEAT 500ML @ 9.200 9.200',
      '7. KAPAL API KOPI BUBUK 165G @ 15.800 15.800',
      '8. OREO VANILLA 119.6G 9.800',
      '9. REXONA MEN ROLL ON 50ML @ 21.500 21.500',
      '10. SILVERQUEEN ALMOND 58G @ 16.900 16.900',
      'TOTAL ITEM: 10',
      'SUBTOTAL: 138.100',
      'PPN 11%: 15.191',
      'TOTAL AKHIR: 138.100',
      'BAYAR (TUNAI): 150.000',
      'KEMBALI: 11.900',
    ]);

    expect(r.items.length, 10);
    expect(r.items[0].name, 'Indomie Goreng Spesial');
    expect(r.items[0].qty, 5);
    expect(r.items[0].price, 3100);
    expect(r.items[0].total, 15500);
    expect(r.items[1].qty, 2);
    expect(r.items[1].price, 3500);
    expect(r.items[3].qty, 2);
    expect(r.items[3].price, 7200);
    expect(r.items[2].qty, 1);
    expect(r.items[2].price, 11500);
    expect(r.items[7].qty, 1);
    expect(r.items[7].price, 9800);
    expect(r.taxPercent, 11);
    expect(r.taxAmount, 15191);
    expect(r.receiptTotal, 138100);
  });
}
