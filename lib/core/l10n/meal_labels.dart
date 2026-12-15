import 'package:ascendfit/domain/models/food_models.dart';

import 'app_strings.dart';

String mealLabel(MealType meal) => switch (meal) {
  MealType.breakfast => AppStrings.mealBreakfast,
  MealType.lunch => AppStrings.mealLunch,
  MealType.dinner => AppStrings.mealDinner,
  MealType.snack => AppStrings.mealSnack,
};
