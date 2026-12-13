import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final latestTargetProvider = FutureProvider<NutritionTarget?>((ref) {
  return ref.watch(nutritionRepositoryProvider).getLatestTarget();
});

final activeProgramProvider = FutureProvider<WorkoutProgram?>((ref) {
  return ref.watch(programRepositoryProvider).getActiveProgram();
});
