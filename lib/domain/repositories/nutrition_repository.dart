import '../models/nutrition_target.dart';

abstract class NutritionRepository {
  Future<NutritionTarget?> getLatestTarget();
  Future<void> saveTarget(NutritionTarget target);
}
