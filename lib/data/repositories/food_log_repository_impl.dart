import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/food_models.dart';
import '../../domain/repositories/food_log_repository.dart';
import '../local/app_database.dart';

class FoodLogRepositoryImpl implements FoodLogRepository {
  FoodLogRepositoryImpl(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<List<FoodLogEntry>> getForDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final rows =
        await (_db.select(_db.foodLogEntries)
              ..where(
                (t) =>
                    t.deletedAt.isNull() &
                    t.loggedOn.isBiggerOrEqualValue(start) &
                    t.loggedOn.isSmallerThanValue(end),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    return [
      for (final r in rows)
        FoodLogEntry(
          id: r.id,
          loggedOn: r.loggedOn,
          meal: r.meal,
          foodId: r.foodId,
          name: r.name,
          grams: r.grams,
          kcal: r.kcal,
          proteinG: r.proteinG,
          carbsG: r.carbsG,
          fatG: r.fatG,
        ),
    ];
  }

  @override
  Future<String> add(FoodLogEntry e) async {
    final now = _now();
    final id = _uuid.v4();
    await _db
        .into(_db.foodLogEntries)
        .insert(
          FoodLogEntriesCompanion.insert(
            id: id,
            loggedOn: DateTime(
              e.loggedOn.year,
              e.loggedOn.month,
              e.loggedOn.day,
            ),
            meal: e.meal,
            foodId: Value(e.foodId),
            name: e.name,
            grams: e.grams,
            kcal: e.kcal,
            proteinG: e.proteinG,
            carbsG: e.carbsG,
            fatG: e.fatG,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  @override
  Future<void> update(FoodLogEntry e) async {
    final id = e.id;
    if (id == null || id.isEmpty) {
      throw ArgumentError.value(e.id, 'entry.id', 'must not be null or empty');
    }
    final now = _now();
    await (_db.update(
      _db.foodLogEntries,
    )..where((t) => t.id.equals(id))).write(
      FoodLogEntriesCompanion(
        loggedOn: Value(
          DateTime(e.loggedOn.year, e.loggedOn.month, e.loggedOn.day),
        ),
        meal: Value(e.meal),
        foodId: Value(e.foodId),
        name: Value(e.name),
        grams: Value(e.grams),
        kcal: Value(e.kcal),
        proteinG: Value(e.proteinG),
        carbsG: Value(e.carbsG),
        fatG: Value(e.fatG),
        updatedAt: Value(now),
        syncState: const Value('pending'),
      ),
    );
  }

  @override
  Future<void> delete(String id) async {
    final now = _now();
    await (_db.update(_db.foodLogEntries)..where((t) => t.id.equals(id))).write(
      FoodLogEntriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value('pending'),
      ),
    );
  }
}
