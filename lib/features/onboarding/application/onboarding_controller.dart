import 'package:ascendfit/domain/models/body_measurement.dart';

import 'dart:math' as math;

import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'onboarding_plan.dart';
import 'onboarding_state.dart';

int _clampInt(int value, int min, int max) =>
    math.max(min, math.min(max, value));

double _clampDouble(double value, double min, double max) =>
    math.max(min, math.min(max, value));

class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void setSex(Sex value) => state = state.copyWith(sex: value);

  void setAge(int value) => state = state.copyWith(
    age: _clampInt(value, SafetyLimits.minAge, SafetyLimits.maxAge),
  );

  void setHeight(double value) => state = state.copyWith(
    heightCm: _clampDouble(
      value.roundToDouble(),
      SafetyLimits.minHeightCm,
      SafetyLimits.maxHeightCm,
    ),
  );

  void setWeight(double value) => state = state.copyWith(
    weightKg: _clampDouble(
      (value * 10).round() / 10,
      SafetyLimits.minWeightKg,
      SafetyLimits.maxWeightKg,
    ),
  );

  void setBodyFat(double? value) {
    state = value == null
        ? state.copyWith(clearBodyFat: true)
        : state.copyWith(bodyFatPct: value);
  }

  void setGoal(Goal value) => state = state.copyWith(goal: value);

  void setPhysique(String id) => state = state.copyWith(physiqueId: id);

  void setExperience(ExperienceLevel value) =>
      state = state.copyWith(experience: value);

  void setDays(int value) =>
      state = state.copyWith(daysPerWeek: _clampInt(value, 2, 6));

  void setSessionMinutes(int value) =>
      state = state.copyWith(sessionMinutes: value);

  /// Switching the place also resets the equipment to a sensible preset.
  void setPlace(TrainingPlace place) {
    state = state.copyWith(
      place: place,
      equipment: place == TrainingPlace.gym
          ? OnboardingState.gymEquipment
          : OnboardingState.homeEquipment,
    );
  }

  void toggleEquipment(Equipment item) {
    final next = {...state.equipment};
    if (!next.remove(item)) next.add(item);
    state = state.copyWith(equipment: next);
  }

  /// Builds the plan and saves it. Throws if the input is unsafe or saving fails.
  Future<void> finish() async {
    final plan = buildOnboardingPlan(state);
    await ref.read(profileRepositoryProvider).saveSetup(plan.setup);
    await ref.read(nutritionRepositoryProvider).saveTarget(plan.target);
    await ref
        .read(programRepositoryProvider)
        .saveActiveProgram(plan.program, name: state.physiqueId);
    await ref
        .read(measurementRepositoryProvider)
        .add(
          BodyMeasurement(
            measuredAt: DateTime.now(),
            weightKg: plan.setup.profile.weightKg,
            bodyFatPct: plan.setup.profile.bodyFatPct,
          ),
        );
  }
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );

/// The plan for the current answers, or null when the input is not allowed.
final onboardingPlanProvider = Provider.autoDispose<OnboardingPlan?>((ref) {
  final state = ref.watch(onboardingControllerProvider);
  try {
    return buildOnboardingPlan(state);
  } on InvalidProfileException {
    return null;
  }
});
