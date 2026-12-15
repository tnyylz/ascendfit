import '../models/food_models.dart';

abstract class FoodLogRepository {
  /// Entries of one day, oldest first. Deleted entries are not returned.
  Future<List<FoodLogEntry>> getForDay(DateTime day);

  Future<void> add(FoodLogEntry entry);

  Future<void> delete(String id);
}
