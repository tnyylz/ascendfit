import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/nutrition/food_catalog.dart';
import 'package:ascendfit/domain/nutrition/food_search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('catalog data', () {
    test('ids are unique and serving sizes are positive', () {
      final ids = FoodCatalog.all.map((f) => f.id).toSet();
      expect(ids.length, FoodCatalog.all.length);
      for (final f in FoodCatalog.all) {
        expect(f.servingGrams, greaterThan(0), reason: f.id);
        expect(f.kcal100, greaterThanOrEqualTo(0), reason: f.id);
      }
    });

    test('calories roughly match the macros (4P + 4C + 9F)', () {
      for (final f in FoodCatalog.all) {
        final calculated = 4 * f.protein100 + 4 * f.carbs100 + 9 * f.fat100;
        final tolerance = f.kcal100 * 0.15 < 8 ? 8 : f.kcal100 * 0.15;
        expect(
          (calculated - f.kcal100).abs(),
          lessThanOrEqualTo(tolerance),
          reason: '${f.id}: listed ${f.kcal100}, calculated $calculated',
        );
      }
    });
  });

  group('search', () {
    test('folds Turkish letters and case', () {
      expect(normalizeForSearch('Yo\u011furt'), 'yogurt');
      expect(normalizeForSearch('\u0130ZGARA'), 'izgara');
      expect(normalizeForSearch('\u00c7orba'), 'corba');
    });

    test('finds foods with plain ASCII typing', () {
      final ids = searchFoods('corba').map((f) => f.id);
      expect(ids, contains('lentil_soup'));
      expect(searchFoods('yogurt').map((f) => f.id), contains('yogurt'));
    });

    test('an empty query returns the whole catalog', () {
      expect(searchFoods('').length, FoodCatalog.all.length);
    });

    test('an unknown word returns nothing', () {
      expect(searchFoods('zzzzzz'), isEmpty);
    });
  });

  group('entries', () {
    test('fromFood scales the values by the grams', () {
      final banana = FoodCatalog.all.firstWhere((f) => f.id == 'banana');
      final entry = FoodLogEntry.fromFood(
        banana,
        loggedOn: DateTime(2026, 12, 14, 18, 30),
        meal: MealType.snack,
        grams: 120,
      );
      expect(entry.kcal, closeTo(106.8, 0.01));
      expect(entry.loggedOn, DateTime(2026, 12, 14));
      expect(entry.foodId, 'banana');
    });

    test('totals add up', () {
      final oats = FoodCatalog.all.firstWhere((f) => f.id == 'oats');
      final day = DateTime(2026, 12, 14);
      final a = FoodLogEntry.fromFood(
        oats,
        loggedOn: day,
        meal: MealType.breakfast,
        grams: 40,
      );
      final b = FoodLogEntry.fromFood(
        oats,
        loggedOn: day,
        meal: MealType.snack,
        grams: 60,
      );
      final totals = MacroTotals.of([a, b]);
      expect(totals.kcal, closeTo(389, 0.01));
      expect(MacroTotals.of(const []).kcal, 0);
    });
  });
}
