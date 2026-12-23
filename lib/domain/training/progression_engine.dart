import 'dart:math' as math;

import '../models/training_enums.dart';
import '../models/workout_log.dart';
import '../models/workout_program.dart';

enum SuggestionReason {
  firstTime,
  increaseWeight,
  addReps,
  repeat,
  reduceWeight,
}

class SetSuggestion {
  const SetSuggestion({
    required this.weightKg,
    required this.reps,
    required this.reason,
  });

  /// Null when there is no history: the user picks the first weight.
  final double? weightKg;
  final int reps;
  final SuggestionReason reason;
}

/// Tunable starting values. Must be reviewed by a coach before release.
class ProgressionRules {
  /// Smallest weight jump per equipment type.
  static double increment(Equipment equipment) => switch (equipment) {
    Equipment.barbell => 2.5,
    Equipment.dumbbell => 2.0,
    Equipment.machine => 2.5,
    Equipment.cable => 2.5,
    Equipment.pullUpBar => 2.5,
    Equipment.bodyweight => 2.5,
  };

  /// Sets lighter than this share of the heaviest set count as warm-ups.
  static const double warmupShare = 0.8;
}

/// Double progression: first add reps inside the range, then add weight.
/// [lastSets] are the sets of this exercise from the previous finished session.
SetSuggestion suggestNextSet({
  required ProgramExercise prescription,
  required Equipment equipment,
  required List<LoggedSet> lastSets,
}) {
  final repMin = prescription.repMin;
  final repMax = prescription.repMax;

  if (lastSets.isEmpty) {
    return SetSuggestion(
      weightKg: null,
      reps: ((repMin + repMax) / 2).round(),
      reason: SuggestionReason.firstTime,
    );
  }

  final top = lastSets.map((s) => s.weightKg).reduce(math.max);
  final work = [
    for (final s in lastSets)
      if (s.weightKg >= top * ProgressionRules.warmupShare) s,
  ];
  final minReps = work.map((s) => s.reps).reduce(math.min);

  final step = ProgressionRules.increment(equipment);
  double snap(double w) => (w / step).round() * step;

  final rirValues = [
    for (final s in work)
      if (s.rir != null) s.rir!,
  ];
  final double? avgRir = rirValues.isEmpty
      ? null
      : rirValues.reduce((a, b) => a + b) / rirValues.length;

  if (minReps >= repMax) {
    final snapped = snap(top + step);
    return SetSuggestion(
      weightKg: snapped > top ? snapped : top + step,
      reps: repMin,
      reason: SuggestionReason.increaseWeight,
    );
  }

  if (minReps >= repMin) {
    // If the user hit RIR 0 (failure) while targetRir >= 2, hold reps steady
    // to consolidate form and recovery before pushing higher.
    if (avgRir != null && avgRir <= 0.5 && prescription.targetRir >= 2) {
      return SetSuggestion(
        weightKg: top,
        reps: minReps,
        reason: SuggestionReason.repeat,
      );
    }
    return SetSuggestion(
      weightKg: top,
      reps: math.min(minReps + 1, repMax),
      reason: SuggestionReason.addReps,
    );
  }

  if (work.length >= 2 && work.every((s) => s.reps < repMin)) {
    var lower = snap(top - step);
    if (lower >= top) lower = top - step;
    return SetSuggestion(
      weightKg: lower < 0 ? 0 : lower,
      reps: repMin,
      reason: SuggestionReason.reduceWeight,
    );
  }

  return SetSuggestion(
    weightKg: top,
    reps: repMin,
    reason: SuggestionReason.repeat,
  );
}

class BarbellPlateBreakdown {
  const BarbellPlateBreakdown({
    required this.barKg,
    required this.platesPerSide,
    required this.achievedTotalKg,
  });

  final double barKg;
  final List<double> platesPerSide;
  final double achievedTotalKg;
}

/// Computes the greedy per-side plate breakdown for [targetKg] on a [barKg]
/// barbell using standard gym plate denominations.
BarbellPlateBreakdown calculateBarbellPlates(
  double targetKg, {
  double barKg = 20.0,
  List<double> availablePlates = const [20, 15, 10, 5, 2.5, 1.25],
}) {
  if (targetKg <= barKg) {
    return BarbellPlateBreakdown(
      barKg: barKg,
      platesPerSide: const [],
      achievedTotalKg: barKg,
    );
  }
  var remainingPerSide = (targetKg - barKg) / 2.0;
  final picked = <double>[];
  for (final plate in availablePlates) {
    while (remainingPerSide + 1e-6 >= plate) {
      picked.add(plate);
      remainingPerSide -= plate;
    }
  }
  final perSideTotal = picked.fold<double>(0, (sum, p) => sum + p);
  return BarbellPlateBreakdown(
    barKg: barKg,
    platesPerSide: List.unmodifiable(picked),
    achievedTotalKg: barKg + perSideTotal * 2,
  );
}

/// Suggests a deload week after sustained high training density (>= 18 finished
/// sessions in the past 28 days).
bool shouldSuggestDeload(List<WorkoutSession> sessions, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final windowStart = ref.subtract(const Duration(days: 28));
  var count = 0;
  for (final s in sessions) {
    if (!s.isFinished) continue;
    final d = s.endedAt ?? s.startedAt;
    if (!d.isBefore(windowStart) && !d.isAfter(ref)) {
      count++;
    }
  }
  return count >= 18;
}
