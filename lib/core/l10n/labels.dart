import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_program.dart';

import 'app_strings.dart';

String goalOptionTitle(Goal goal) => switch (goal) {
  Goal.gainMuscle => AppStrings.goalGain,
  Goal.loseFat => AppStrings.goalLose,
  Goal.maintain => AppStrings.goalMaintain,
};

String goalOptionDescription(Goal goal) => switch (goal) {
  Goal.gainMuscle => AppStrings.goalGainDesc,
  Goal.loseFat => AppStrings.goalLoseDesc,
  Goal.maintain => AppStrings.goalMaintainDesc,
};

String goalNoun(Goal goal) => switch (goal) {
  Goal.gainMuscle => AppStrings.goalNounGain,
  Goal.loseFat => AppStrings.goalNounLose,
  Goal.maintain => AppStrings.goalNounMaintain,
};

String experienceLabel(ExperienceLevel level) => switch (level) {
  ExperienceLevel.beginner => AppStrings.experienceBeginner,
  ExperienceLevel.intermediate => AppStrings.experienceIntermediate,
  ExperienceLevel.advanced => AppStrings.experienceAdvanced,
};

String equipmentLabel(Equipment equipment) => switch (equipment) {
  Equipment.barbell => AppStrings.equipBarbell,
  Equipment.dumbbell => AppStrings.equipDumbbell,
  Equipment.machine => AppStrings.equipMachine,
  Equipment.cable => AppStrings.equipCable,
  Equipment.pullUpBar => AppStrings.equipPullUpBar,
  Equipment.bodyweight => AppStrings.equipBodyweight,
};

String focusLabel(DayFocus focus) => switch (focus) {
  DayFocus.fullBody => AppStrings.focusFullBody,
  DayFocus.upper => AppStrings.focusUpper,
  DayFocus.lower => AppStrings.focusLower,
  DayFocus.push => AppStrings.focusPush,
  DayFocus.pull => AppStrings.focusPull,
  DayFocus.legs => AppStrings.focusLegs,
};

/// [weekdayIndex]: 0 = Monday ... 6 = Sunday.
String weekdayShort(int weekdayIndex) => AppStrings.weekdaysShort[weekdayIndex];

/// A letter (A, B, C...) is added only when the same focus appears more than
/// once in the week, for example "Upper Body A" and "Upper Body B".
String programDayLabel(WorkoutProgram program, ProgramDay day) {
  final sameFocus = program.days.where((d) => d.focus == day.focus).length;
  final base = focusLabel(day.focus);
  if (sameFocus <= 1) return base;
  final letter = String.fromCharCode(65 + day.variant - 1);
  return '$base $letter';
}

String nutritionWarningText(NutritionWarning warning) => switch (warning) {
  NutritionWarning.calorieFloorApplied => AppStrings.warnCalorieFloor,
  NutritionWarning.carbsTooLow => AppStrings.warnCarbsLow,
};

String programWarningText(ProgramWarning warning) => switch (warning) {
  ProgramWarning.volumeReducedForTime => AppStrings.warnVolumeReduced,
  ProgramWarning.noExerciseAvailable => AppStrings.warnNoExercise,
  ProgramWarning.sessionStillTooLong => AppStrings.warnSessionLong,
};

/// "barbell_bench_press" -> "Barbell Bench Press".
String exerciseDisplayName(String exerciseId) {
  return exerciseId
      .split('_')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}
