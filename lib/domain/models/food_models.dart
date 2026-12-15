enum MealType { breakfast, lunch, dinner, snack }

/// A food from the built-in catalog. Nutrition values are per 100 g.
class FoodItem {
  const FoodItem(
    this.id,
    this.name,
    this.kcal100,
    this.protein100,
    this.carbs100,
    this.fat100,
    this.servingLabel,
    this.servingGrams,
  );

  final String id;
  final String name;
  final double kcal100;
  final double protein100;
  final double carbs100;
  final double fat100;
  final String servingLabel;
  final double servingGrams;
}

/// One logged food. It is a snapshot: values stay the same even if the
/// catalog changes later.
class FoodLogEntry {
  const FoodLogEntry({
    this.id,
    required this.loggedOn,
    required this.meal,
    this.foodId,
    required this.name,
    required this.grams,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  factory FoodLogEntry.fromFood(
    FoodItem food, {
    required DateTime loggedOn,
    required MealType meal,
    required double grams,
  }) {
    final k = grams / 100;
    return FoodLogEntry(
      loggedOn: DateTime(loggedOn.year, loggedOn.month, loggedOn.day),
      meal: meal,
      foodId: food.id,
      name: food.name,
      grams: grams,
      kcal: food.kcal100 * k,
      proteinG: food.protein100 * k,
      carbsG: food.carbs100 * k,
      fatG: food.fat100 * k,
    );
  }

  /// Null until the entry has been saved.
  final String? id;

  /// Midnight of the day the food was eaten.
  final DateTime loggedOn;
  final MealType meal;
  final String? foodId;
  final String name;
  final double grams;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
}

class MacroTotals {
  const MacroTotals({
    this.kcal = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });

  factory MacroTotals.of(Iterable<FoodLogEntry> entries) {
    var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0;
    for (final e in entries) {
      kcal += e.kcal;
      protein += e.proteinG;
      carbs += e.carbsG;
      fat += e.fatG;
    }
    return MacroTotals(kcal: kcal, proteinG: protein, carbsG: carbs, fatG: fat);
  }

  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
}
