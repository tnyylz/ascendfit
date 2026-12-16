import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Food entries of one day. After adding or deleting an entry call
/// ref.invalidate(foodLogProvider) to refresh every screen that shows them.
final foodLogProvider = FutureProvider.family<List<FoodLogEntry>, DateTime>((
  ref,
  day,
) {
  return ref.watch(foodLogRepositoryProvider).getForDay(day);
});

final customFoodsProvider = FutureProvider<List<FoodItem>>((ref) {
  return ref.watch(customFoodRepositoryProvider).getAll();
});
