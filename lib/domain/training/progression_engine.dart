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

  if (minReps >= repMax) {
    final snapped = snap(top + step);
    return SetSuggestion(
      weightKg: snapped > top ? snapped : top + step,
      reps: repMin,
      reason: SuggestionReason.increaseWeight,
    );
  }

  if (minReps >= repMin) {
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
