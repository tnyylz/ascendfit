import 'dart:math' as math;

import '../models/nutrition_target.dart';
import '../models/user_profile.dart';
import 'bmr_calculator.dart';
import 'nutrition_constants.dart';
import 'safety_limits.dart';
import 'tdee_calculator.dart';

NutritionTarget calculateNutritionTarget(UserProfile p) {
  final issues = SafetyLimits.validate(p);
  if (issues.isNotEmpty) throw InvalidProfileException(issues);

  final warnings = <NutritionWarning>[];
  final bmr = calculateBmr(p);
  final tdee = calculateTdee(p);

  // 1) Hedef kalori + güvenli taban
  var kcal = tdee * NutritionConstants.goalFactor(p.goal);
  final floor = SafetyLimits.kcalFloor(p.sex).toDouble();
  if (kcal < floor) {
    kcal = floor;
    warnings.add(NutritionWarning.calorieFloorApplied);
  }
  final kcalInt = kcal.round();

  // 2) Protein
  final proteinG = (p.weightKg * NutritionConstants.proteinPerKg(p.goal))
      .round();

  // 3) Yağ: kilo bazlı değer ile kalorinin en az %20'si arasından büyüğü
  final fatByWeight = p.weightKg * NutritionConstants.fatGramsPerKg(p.goal);
  final fatByShare =
      kcalInt *
      NutritionConstants.minFatKcalShare /
      NutritionConstants.kcalPerGramFat;
  final fatG = math.max(fatByWeight, fatByShare).round();

  // 4) Karbonhidrat: kalan kalori
  final remainingKcal =
      kcalInt -
      proteinG * NutritionConstants.kcalPerGramProtein -
      fatG * NutritionConstants.kcalPerGramFat;
  var carbsG = (remainingKcal / NutritionConstants.kcalPerGramCarbs).round();
  if (carbsG < NutritionConstants.carbsWarningG) {
    warnings.add(NutritionWarning.carbsTooLow);
  }
  carbsG = math.max(carbsG, 0);

  return NutritionTarget(
    bmr: bmr,
    tdee: tdee,
    kcal: kcalInt,
    proteinG: proteinG,
    carbsG: carbsG,
    fatG: fatG,
    warnings: warnings,
  );
}
