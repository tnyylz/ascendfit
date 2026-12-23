import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/enum_parsing.dart';
import '../../domain/models/nutrition_target.dart';
import '../../domain/repositories/nutrition_repository.dart';
import '../local/app_database.dart';

class NutritionRepositoryImpl implements NutritionRepository {
  NutritionRepositoryImpl(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<void> saveTarget(NutritionTarget target) async {
    final now = _now();
    await _db
        .into(_db.nutritionTargets)
        .insert(
          NutritionTargetsCompanion.insert(
            id: _uuid.v4(),
            validFrom: now,
            kcal: target.kcal,
            proteinG: target.proteinG,
            carbsG: target.carbsG,
            fatG: target.fatG,
            bmr: target.bmr,
            tdee: target.tdee,
            warnings: Value(target.warnings.map((w) => w.name).join(',')),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  @override
  Future<NutritionTarget?> getLatestTarget() async {
    final row =
        await (_db.select(_db.nutritionTargets)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([
                (t) => OrderingTerm.desc(t.validFrom),
                (t) => OrderingTerm.desc(t.createdAt),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) return null;

    return NutritionTarget(
      bmr: row.bmr,
      tdee: row.tdee,
      kcal: row.kcal,
      proteinG: row.proteinG,
      carbsG: row.carbsG,
      fatG: row.fatG,
      warnings: row.warnings
          .split(',')
          .where((s) => s.isNotEmpty)
          .map((s) => tryEnumByName(NutritionWarning.values, s)).whereType<NutritionWarning>()
          .toList(),
    );
  }
}
