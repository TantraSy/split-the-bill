class Item {
  final String name;
  final int price; // total harga baris item, rupiah
  final List<String> eaters;
  Item(this.name, this.price, this.eaters);
}

class PersonResult {
  final String name;
  int subtotal = 0, service = 0, tax = 0, discount = 0, shipping = 0;

  /// rincian item yang dimakan orang ini (nama item, bagiannya)
  final lines = <MapEntry<String, int>>[];
  PersonResult(this.name);
  int get total => subtotal + service + tax - discount + shipping;
}

/// Bagi [total] sesuai [weights]; hasil dijamin berjumlah tepat [total]
/// (metode largest remainder, semua integer rupiah).
List<int> allocate(int total, List<int> weights) {
  final sumW = weights.fold(0, (a, b) => a + b);
  if (sumW == 0) return List.filled(weights.length, 0);
  final t = total.abs();
  final sign = total < 0 ? -1 : 1;
  final base = weights.map((w) => t * w ~/ sumW).toList();
  final rest = t - base.fold(0, (a, b) => a + b);
  final order = List.generate(weights.length, (i) => i)
    ..sort(
        (a, b) => ((t * weights[b]) % sumW).compareTo((t * weights[a]) % sumW));
  for (var k = 0; k < rest; k++) {
    base[order[k]]++;
  }
  return base.map((v) => v * sign).toList();
}

/// Service, pajak, diskon: proporsional terhadap subtotal tiap orang.
/// Ongkir: dibagi rata. Item bersama: dibagi rata antar yang makan.
Map<String, PersonResult> splitBill({
  required List<Item> items,
  required int service,
  required int tax,
  required int discount,
  required int shipping,
}) {
  final people = <String, PersonResult>{};
  for (final it in items) {
    final shares = allocate(it.price, List.filled(it.eaters.length, 1));
    for (var i = 0; i < it.eaters.length; i++) {
      final p =
          people.putIfAbsent(it.eaters[i], () => PersonResult(it.eaters[i]));
      p.subtotal += shares[i];
      p.lines.add(MapEntry(it.name, shares[i]));
    }
  }
  final list = people.values.toList();
  final w = list.map((p) => p.subtotal).toList();
  final s = allocate(service, w);
  final t = allocate(tax, w);
  final d = allocate(discount, w);
  final o = allocate(shipping, List.filled(list.length, 1));
  for (var i = 0; i < list.length; i++) {
    list[i].service = s[i];
    list[i].tax = t[i];
    list[i].discount = d[i];
    list[i].shipping = o[i];
  }
  return people;
}
