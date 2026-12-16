import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'progress_stats.dart';

export 'progress_stats.dart';

/// All saved body measurements, oldest first.
/// After saving a new one, call ref.invalidate(measurementsProvider).
final measurementsProvider = FutureProvider<List<BodyMeasurement>>((ref) {
  return ref.watch(measurementRepositoryProvider).getAll();
});

/// Finished workout sessions, newest first.
/// After finishing or discarding a workout, call
/// ref.invalidate(recentWorkoutSessionsProvider).
final recentWorkoutSessionsProvider = FutureProvider<List<WorkoutSession>>((
  ref,
) {
  return ref.watch(workoutRepositoryProvider).getRecentSessions(limit: 100);
});

List<WorkoutSession> _sessionsOf(Ref ref) =>
    ref.watch(recentWorkoutSessionsProvider).value ?? const <WorkoutSession>[];

final progressStatsProvider = Provider<ProgressStats>((ref) {
  return ProgressStats.fromSessions(_sessionsOf(ref));
});

/// Every exercise's best set, ranked by estimated 1RM.
final personalRecordsProvider = Provider<List<PersonalRecordItem>>((ref) {
  return personalRecordList(_sessionsOf(ref));
});

final trainedExercisesProvider = Provider<List<String>>((ref) {
  return trainedExerciseIds(_sessionsOf(ref));
});

final strengthHistoryProvider = Provider.family<List<StrengthPoint>, String>((
  ref,
  exerciseId,
) {
  return strengthHistory(_sessionsOf(ref), exerciseId);
});
