import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/training/week_schedule.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final latestTargetProvider = FutureProvider<NutritionTarget?>((ref) {
  return ref.watch(nutritionRepositoryProvider).getLatestTarget();
});

final activeProgramProvider = FutureProvider<WorkoutProgram?>((ref) {
  return ref.watch(programRepositoryProvider).getActiveProgram();
});

/// Automatically recommends the next program day index based on the most
/// recently finished session linked to a program day.
final recommendedDayIndexProvider = Provider<int>((ref) {
  final program = ref.watch(activeProgramProvider).value;
  if (program == null || program.days.isEmpty) return 0;

  final sessions =
      ref.watch(recentWorkoutSessionsProvider).value ??
      const <WorkoutSession>[];
  int? lastDayIndex;
  for (final s in sessions) {
    if (s.isFinished && s.dayIndex != null) {
      lastDayIndex = s.dayIndex;
      break;
    }
  }

  return nextProgramDayIndex(
    dayCount: program.days.length,
    lastFinishedDayIndex: lastDayIndex,
  );
});

/// Whether the user has already finished at least one workout today.
final completedTodayProvider = Provider<bool>((ref) {
  final sessions =
      ref.watch(recentWorkoutSessionsProvider).value ??
      const <WorkoutSession>[];
  final now = DateTime.now();
  for (final s in sessions) {
    if (!s.isFinished) continue;
    final refDate = s.endedAt ?? s.startedAt;
    if (refDate.year == now.year &&
        refDate.month == now.month &&
        refDate.day == now.day) {
      return true;
    }
  }
  return false;
});

/// Counts consecutive days with at least one finished workout ending today or
/// yesterday (so an ongoing day doesn't break the streak before evening).
int calculateWorkoutStreak(List<WorkoutSession> sessions, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final days = <DateTime>{};
  for (final s in sessions) {
    if (!s.isFinished) continue;
    final d = s.endedAt ?? s.startedAt;
    days.add(DateTime(d.year, d.month, d.day));
  }
  if (days.isEmpty) return 0;

  var cursor = days.contains(today)
      ? today
      : today.subtract(const Duration(days: 1));
  if (!days.contains(cursor)) return 0;

  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

final workoutStreakProvider = Provider<int>((ref) {
  final sessions =
      ref.watch(recentWorkoutSessionsProvider).value ??
      const <WorkoutSession>[];
  return calculateWorkoutStreak(sessions);
});

/// Program day indices completed at least once during the current week
/// (starting Monday 00:00 local time).
final completedDaysThisWeekProvider = Provider<Set<int>>((ref) {
  final sessions =
      ref.watch(recentWorkoutSessionsProvider).value ??
      const <WorkoutSession>[];
  final now = DateTime.now();
  final monday = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: now.weekday - 1));

  final completed = <int>{};
  for (final s in sessions) {
    if (!s.isFinished || s.dayIndex == null) continue;
    final refDate = s.endedAt ?? s.startedAt;
    if (!refDate.isBefore(monday)) {
      completed.add(s.dayIndex!);
    }
  }
  return completed;
});
