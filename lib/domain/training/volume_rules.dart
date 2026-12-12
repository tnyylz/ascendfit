import 'dart:math' as math;

import '../models/exercise.dart';
import '../models/training_enums.dart';
import '../models/workout_program.dart';
import '../physique/physique_goal.dart';

/// Tunable starting values. Must be reviewed by a coach before release.
class VolumeRules {
  /// Direct weekly sets for a normal muscle, by experience.
  static const Map<ExperienceLevel, int> baseWeeklySets = {
    ExperienceLevel.beginner: 8,
    ExperienceLevel.intermediate: 12,
    ExperienceLevel.advanced: 16,
  };

  /// Some muscles get indirect work from compound lifts, so they need less.
  static const Map<MuscleGroup, double> muscleScale = {
    MuscleGroup.chest: 1.0,
    MuscleGroup.back: 1.1,
    MuscleGroup.shoulders: 0.5,
    MuscleGroup.sideDelts: 1.0,
    MuscleGroup.rearDelts: 0.7,
    MuscleGroup.biceps: 0.8,
    MuscleGroup.triceps: 0.8,
    MuscleGroup.quads: 1.0,
    MuscleGroup.hamstrings: 0.8,
    MuscleGroup.glutes: 0.8,
    MuscleGroup.calves: 0.7,
    MuscleGroup.abs: 0.6,
  };

  static const double priorityFactor = 1.3;
  static const double deemphasizedFactor = 0.7;

  static const int minWeeklySets = 2;
  static const int maxWeeklySets = 22;

  static const int maxSetsPerMusclePerSession = 10;
  static const int minSetsPerExercise = 2;
  static const int maxSetsPerExercise = 5;

  // Session time model
  static const int minSessionMinutes = 30;
  static const int warmupMinutes = 5;
  static const int setWorkSeconds = 40;
  static const int restCompoundSeconds = 120;
  static const int restIsolationSeconds = 75;

  static int weeklyTarget(
    MuscleGroup muscle,
    ExperienceLevel level,
    PhysiqueGoal physique,
  ) {
    var factor = 1.0;
    if (physique.priority.contains(muscle)) {
      factor = priorityFactor;
    } else if (physique.deemphasized.contains(muscle)) {
      factor = deemphasizedFactor;
    }
    final value = baseWeeklySets[level]! * muscleScale[muscle]! * factor;
    return math.max(minWeeklySets, math.min(maxWeeklySets, value.round()));
  }

  static int exerciseCountForSets(int sets) {
    if (sets <= 4) return 1;
    if (sets <= 8) return 2;
    return 3;
  }

  static (int, int) repRange(Exercise exercise) {
    if (exercise.isCompound) return (6, 10);
    if (exercise.primary == MuscleGroup.calves ||
        exercise.primary == MuscleGroup.abs) {
      return (12, 20);
    }
    return (10, 15);
  }

  static int restSeconds(Exercise exercise) =>
      exercise.isCompound ? restCompoundSeconds : restIsolationSeconds;

  static int estimateMinutes(List<ProgramExercise> exercises) {
    var seconds = 0;
    for (final e in exercises) {
      seconds += e.sets * (setWorkSeconds + e.restSeconds);
    }
    return warmupMinutes + (seconds / 60).ceil();
  }
}
