import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sets of an exercise from its most recent finished session.
/// Call ref.invalidate(lastPerformanceProvider) after finishing a workout.
final lastPerformanceProvider = FutureProvider.family<List<LoggedSet>, String>((
  ref,
  exerciseId,
) {
  return ref.watch(workoutRepositoryProvider).getLastPerformance(exerciseId);
});
