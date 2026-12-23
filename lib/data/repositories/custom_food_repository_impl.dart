import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/food_models.dart';
import '../local/app_database.dart';

class CustomFoodRepository {
  CustomFoodRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  Future<List<FoodItem>> getAll() async {
    final rows =
        await (_db.select(_db.customFoods)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    return [
      for (final r in rows)
        FoodItem(
          r.id,
          r.name,
          r.kcal100,
          r.protein100,
          r.carbs100,
          r.fat100,
          r.servingLabel,
          r.servingGrams,
        ),
    ];
  }

  Future<FoodItem> add({
    required String name,
    required double kcal100,
    required double protein100,
    required double carbs100,
    required double fat100,
    String servingLabel = '100 g',
    double servingGrams = 100,
  }) async {
    final now = _now();
    final id = 'custom_${_uuid.v4()}';
    final cleanServingGrams = servingGrams > 0 ? servingGrams : 100.0;
    final cleanServingLabel = servingLabel.trim().isEmpty
        ? '100 g'
        : servingLabel.trim();
    final cleanName = name.trim();

    await _db
        .into(_db.customFoods)
        .insert(
          CustomFoodsCompanion.insert(
            id: id,
            name: cleanName,
            kcal100: kcal100,
            protein100: protein100,
            carbs100: carbs100,
            fat100: fat100,
            servingLabel: cleanServingLabel,
            servingGrams: cleanServingGrams,
            createdAt: now,
            updatedAt: now,
          ),
        );

    return FoodItem(
      id,
      cleanName,
      kcal100,
      protein100,
      carbs100,
      fat100,
      cleanServingLabel,
      cleanServingGrams,
    );
  }

  Future<void> delete(String id) async {
    final now = _now();
    await (_db.update(_db.customFoods)..where((t) => t.id.equals(id))).write(
      CustomFoodsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value('pending'),
      ),
    );
  }
}
