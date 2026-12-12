import '../models/training_enums.dart';

class DayTemplate {
  const DayTemplate(this.focus, this.muscles);

  final DayFocus focus;
  final List<MuscleGroup> muscles;
}

class SplitPlan {
  const SplitPlan(this.type, this.days);

  final SplitType type;
  final List<DayTemplate> days;
}

const _fullBodyA = DayTemplate(DayFocus.fullBody, [
  MuscleGroup.quads,
  MuscleGroup.chest,
  MuscleGroup.back,
  MuscleGroup.sideDelts,
  MuscleGroup.hamstrings,
  MuscleGroup.biceps,
  MuscleGroup.abs,
]);

const _fullBodyB = DayTemplate(DayFocus.fullBody, [
  MuscleGroup.back,
  MuscleGroup.shoulders,
  MuscleGroup.glutes,
  MuscleGroup.quads,
  MuscleGroup.chest,
  MuscleGroup.rearDelts,
  MuscleGroup.triceps,
  MuscleGroup.calves,
]);

const _fullBodyC = DayTemplate(DayFocus.fullBody, [
  MuscleGroup.chest,
  MuscleGroup.back,
  MuscleGroup.quads,
  MuscleGroup.hamstrings,
  MuscleGroup.sideDelts,
  MuscleGroup.biceps,
  MuscleGroup.calves,
]);

const _upperA = DayTemplate(DayFocus.upper, [
  MuscleGroup.chest,
  MuscleGroup.back,
  MuscleGroup.shoulders,
  MuscleGroup.sideDelts,
  MuscleGroup.biceps,
  MuscleGroup.triceps,
]);

const _upperB = DayTemplate(DayFocus.upper, [
  MuscleGroup.back,
  MuscleGroup.chest,
  MuscleGroup.sideDelts,
  MuscleGroup.rearDelts,
  MuscleGroup.triceps,
  MuscleGroup.biceps,
]);

const _lowerA = DayTemplate(DayFocus.lower, [
  MuscleGroup.quads,
  MuscleGroup.hamstrings,
  MuscleGroup.glutes,
  MuscleGroup.calves,
  MuscleGroup.abs,
]);

const _lowerB = DayTemplate(DayFocus.lower, [
  MuscleGroup.hamstrings,
  MuscleGroup.quads,
  MuscleGroup.glutes,
  MuscleGroup.calves,
  MuscleGroup.abs,
]);

const _push = DayTemplate(DayFocus.push, [
  MuscleGroup.chest,
  MuscleGroup.shoulders,
  MuscleGroup.sideDelts,
  MuscleGroup.triceps,
]);

const _pull = DayTemplate(DayFocus.pull, [
  MuscleGroup.back,
  MuscleGroup.rearDelts,
  MuscleGroup.biceps,
  MuscleGroup.abs,
]);

const _legs = DayTemplate(DayFocus.legs, [
  MuscleGroup.quads,
  MuscleGroup.hamstrings,
  MuscleGroup.glutes,
  MuscleGroup.calves,
]);

/// Chooses the weekly split for 2-6 training days.
SplitPlan buildSplitPlan(int daysPerWeek) {
  switch (daysPerWeek) {
    case 2:
      return const SplitPlan(SplitType.fullBody, [_fullBodyA, _fullBodyB]);
    case 3:
      return const SplitPlan(SplitType.fullBody, [
        _fullBodyA,
        _fullBodyB,
        _fullBodyC,
      ]);
    case 4:
      return const SplitPlan(SplitType.upperLower, [
        _upperA,
        _lowerA,
        _upperB,
        _lowerB,
      ]);
    case 5:
      return const SplitPlan(SplitType.upperLowerPushPullLegs, [
        _upperA,
        _lowerA,
        _push,
        _pull,
        _legs,
      ]);
    case 6:
      return const SplitPlan(SplitType.pushPullLegs, [
        _push,
        _pull,
        _legs,
        _push,
        _pull,
        _legs,
      ]);
    default:
      throw ArgumentError.value(
        daysPerWeek,
        'daysPerWeek',
        'must be between 2 and 6',
      );
  }
}
