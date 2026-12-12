import 'training_enums.dart';

class ProgramExercise {
  const ProgramExercise({
    required this.exerciseId,
    required this.muscle,
    required this.isCompound,
    required this.sets,
    required this.repMin,
    required this.repMax,
    required this.restSeconds,
    this.targetRir = 2,
  });

  final String exerciseId;
  final MuscleGroup muscle;
  final bool isCompound;
  final int sets;
  final int repMin;
  final int repMax;
  final int restSeconds;

  /// Reps in reserve: how many reps should be left in the tank.
  final int targetRir;

  ProgramExercise copyWith({int? sets}) {
    return ProgramExercise(
      exerciseId: exerciseId,
      muscle: muscle,
      isCompound: isCompound,
      sets: sets ?? this.sets,
      repMin: repMin,
      repMax: repMax,
      restSeconds: restSeconds,
      targetRir: targetRir,
    );
  }
}

class ProgramDay {
  const ProgramDay({
    required this.index,
    required this.focus,
    required this.variant,
    required this.exercises,
    required this.estimatedMinutes,
  });

  /// 0-based position in the week.
  final int index;
  final DayFocus focus;

  /// 1-based occurrence of this focus in the week (1 = A, 2 = B, ...).
  final int variant;
  final List<ProgramExercise> exercises;
  final int estimatedMinutes;
}

class WorkoutProgram {
  const WorkoutProgram({
    required this.splitType,
    required this.days,
    required this.weeklySets,
    this.warnings = const [],
  });

  final SplitType splitType;
  final List<ProgramDay> days;

  /// Actual sets per muscle per week after all adjustments.
  final Map<MuscleGroup, int> weeklySets;
  final List<ProgramWarning> warnings;
}
