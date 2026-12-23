import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _waterKey(DateTime day) {
  final y = day.year.toString().padLeft(4, '0');
  final m = day.month.toString().padLeft(2, '0');
  final d = day.day.toString().padLeft(2, '0');
  return 'water_ml_${y}_${m}_$d';
}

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

final waterIntakeProvider = FutureProvider.family<int, DateTime>((
  ref,
  day,
) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt(_waterKey(day)) ?? 0;
});

Future<void> adjustWaterIntake(
  WidgetRef ref,
  DateTime day,
  int deltaMl,
) async {
  final prefs = await SharedPreferences.getInstance();
  final key = _waterKey(day);
  final current = prefs.getInt(key) ?? 0;
  final next = (current + deltaMl).clamp(0, 10000);
  await prefs.setInt(key, next);
  ref.invalidate(waterIntakeProvider(day));
}

const _kFavoriteFoodsKey = 'favorite_food_ids_v1';

class FavoriteFoodsNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kFavoriteFoodsKey) ?? const []).toSet();
  }

  Future<void> toggle(String foodId) async {
    final next = {...(state.value ?? const <String>{})};
    if (!next.remove(foodId)) {
      next.add(foodId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavoriteFoodsKey, next.toList()..sort());
    state = AsyncData(next);
  }
}

final favoriteFoodsProvider =
    AsyncNotifierProvider<FavoriteFoodsNotifier, Set<String>>(
      FavoriteFoodsNotifier.new,
    );
