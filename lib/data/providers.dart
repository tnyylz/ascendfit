import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/repositories/food_log_repository.dart';
import '../domain/repositories/measurement_repository.dart';
import '../domain/repositories/nutrition_repository.dart';
import '../domain/repositories/profile_repository.dart';
import '../domain/repositories/program_repository.dart';
import '../domain/repositories/workout_repository.dart';
import 'local/app_database.dart';
import 'repositories/custom_food_repository_impl.dart';
import 'repositories/food_log_repository_impl.dart';
import 'repositories/measurement_repository_impl.dart';
import 'repositories/nutrition_repository_impl.dart';
import 'repositories/profile_repository_impl.dart';
import 'repositories/program_repository_impl.dart';
import 'repositories/workout_repository_impl.dart';

/// Created lazily: the database only opens when something reads it.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final programRepositoryProvider = Provider<ProgramRepository>(
  (ref) => ProgramRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final nutritionRepositoryProvider = Provider<NutritionRepository>(
  (ref) => NutritionRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final measurementRepositoryProvider = Provider<MeasurementRepository>(
  (ref) => MeasurementRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => WorkoutRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final foodLogRepositoryProvider = Provider<FoodLogRepository>(
  (ref) => FoodLogRepositoryImpl(ref.watch(appDatabaseProvider)),
);

final customFoodRepositoryProvider = Provider<CustomFoodRepository>(
  (ref) => CustomFoodRepository(ref.watch(appDatabaseProvider)),
);
