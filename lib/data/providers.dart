import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/repositories/nutrition_repository.dart';
import '../domain/repositories/profile_repository.dart';
import '../domain/repositories/program_repository.dart';
import 'local/app_database.dart';
import 'repositories/nutrition_repository_impl.dart';
import 'repositories/profile_repository_impl.dart';
import 'repositories/program_repository_impl.dart';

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