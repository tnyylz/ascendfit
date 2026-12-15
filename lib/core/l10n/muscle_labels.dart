import 'package:ascendfit/domain/models/training_enums.dart';

import 'app_strings.dart';

String muscleLabel(MuscleGroup muscle) => switch (muscle) {
  MuscleGroup.chest => AppStrings.muscleChest,
  MuscleGroup.back => AppStrings.muscleBack,
  MuscleGroup.shoulders => AppStrings.muscleShoulders,
  MuscleGroup.sideDelts => AppStrings.muscleSideDelts,
  MuscleGroup.rearDelts => AppStrings.muscleRearDelts,
  MuscleGroup.biceps => AppStrings.muscleBiceps,
  MuscleGroup.triceps => AppStrings.muscleTriceps,
  MuscleGroup.quads => AppStrings.muscleQuads,
  MuscleGroup.hamstrings => AppStrings.muscleHamstrings,
  MuscleGroup.glutes => AppStrings.muscleGlutes,
  MuscleGroup.calves => AppStrings.muscleCalves,
  MuscleGroup.abs => AppStrings.muscleAbs,
};
