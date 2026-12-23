import '../models/food_models.dart';

abstract class FoodLogRepository {
  /// Entries of one day, oldest first. Deleted entries are not returned.
  Future<List<FoodLogEntry>> getForDay(DateTime day);

  /// Adds an entry and returns its generated id.
  Future<String> add(FoodLogEntry entry);

  /// Updates an existing entry's macros/grams/meal and marks it pending for sync.
  Future<void> update(FoodLogEntry entry);

  Future<void> delete(String id);
}
