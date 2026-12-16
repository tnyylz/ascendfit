import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/food_tables.dart';
import 'tables/profile_tables.dart';
import 'tables/training_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Profiles,
    BodyMeasurements,
    NutritionTargets,
    Programs,
    ProgramDays,
    ProgramExercises,
    WorkoutSessions,
    WorkoutSets,
    FoodLogEntries,
    CustomFoods,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Pass an executor in tests (in-memory). The app uses the default.
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openDefault());

  static QueryExecutor _openDefault() {
    return driftDatabase(
      name: 'ascendfit',
      // Only used on the web. Both files must be inside the web/ folder.
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  /// 1: first version. 2: food log table added. 3: custom foods table added.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(foodLogEntries);
      }
      if (from < 3) {
        await m.createTable(customFoods);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Deletes every row (children first, because of foreign keys).
  /// Used by the developer reset button.
  Future<void> clearAllData() async {
    await transaction(() async {
      for (final table in allTables.toList().reversed) {
        await delete(table).go();
      }
    });
  }
}
