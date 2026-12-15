import '../models/food_models.dart';
import 'food_catalog.dart';

/// Lowercase and fold Turkish letters so that "yogurt" finds the Turkish
/// spelling with dotless i and soft g. Escapes keep this file ASCII only.
String normalizeForSearch(String input) {
  const fold = {
    '\u00e7': 'c', '\u00c7': 'c', // c with cedilla
    '\u011f': 'g', '\u011e': 'g', // soft g
    '\u0131': 'i', '\u0130': 'i', // dotless i, dotted capital I
    '\u00f6': 'o', '\u00d6': 'o',
    '\u015f': 's', '\u015e': 's',
    '\u00fc': 'u', '\u00dc': 'u',
  };
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(fold[ch] ?? ch);
  }
  return buffer.toString().toLowerCase();
}

/// Foods whose name contains [query]. An empty query returns everything.
/// The result is sorted by name.
List<FoodItem> searchFoods(
  String query, {
  List<FoodItem> catalog = FoodCatalog.all,
}) {
  final q = normalizeForSearch(query.trim());
  final matches = [
    for (final f in catalog)
      if (q.isEmpty || normalizeForSearch(f.name).contains(q)) f,
  ];
  matches.sort(
    (a, b) => normalizeForSearch(a.name).compareTo(normalizeForSearch(b.name)),
  );
  return matches;
}
