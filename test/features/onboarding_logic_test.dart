import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/features/onboarding/application/onboarding_controller.dart';
import 'package:ascendfit/features/onboarding/application/onboarding_plan.dart';
import 'package:ascendfit/features/onboarding/application/onboarding_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderContainer makeContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('defaults match the design mock', () {
    final state = makeContainer().read(onboardingControllerProvider);
    expect(state.sex, Sex.male);
    expect(state.age, 27);
    expect(state.heightCm, 178);
    expect(state.weightKg, 76);
    expect(state.bodyFatPct, isNull);
    expect(state.goal, Goal.gainMuscle);
    expect(state.physiqueId, 'classic_physique');
    expect(state.daysPerWeek, 4);
    expect(state.sessionMinutes, 60);
    expect(state.equipment, OnboardingState.gymEquipment);
  });

  test('values are kept inside the safety limits', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);

    c.setAge(5);
    expect(
      container.read(onboardingControllerProvider).age,
      SafetyLimits.minAge,
    );
    c.setAge(200);
    expect(
      container.read(onboardingControllerProvider).age,
      SafetyLimits.maxAge,
    );

    c.setHeight(10);
    expect(
      container.read(onboardingControllerProvider).heightCm,
      SafetyLimits.minHeightCm,
    );
    c.setWeight(900);
    expect(
      container.read(onboardingControllerProvider).weightKg,
      SafetyLimits.maxWeightKg,
    );
  });

  test('weight moves in half kilo steps', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);
    c.setWeight(76 + 0.5);
    expect(container.read(onboardingControllerProvider).weightKg, 76.5);
  });

  test('body fat is optional and must be in range', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);

    expect(container.read(onboardingControllerProvider).bodyInfoValid, isTrue);
    c.setBodyFat(14);
    expect(container.read(onboardingControllerProvider).bodyInfoValid, isTrue);
    c.setBodyFat(70);
    expect(container.read(onboardingControllerProvider).bodyInfoValid, isFalse);
    c.setBodyFat(0);
    expect(container.read(onboardingControllerProvider).bodyInfoValid, isFalse);
    c.setBodyFat(null);
    expect(container.read(onboardingControllerProvider).bodyFatPct, isNull);
    expect(container.read(onboardingControllerProvider).bodyInfoValid, isTrue);
  });

  test('switching the place resets the equipment preset', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);

    c.setPlace(TrainingPlace.home);
    expect(container.read(onboardingControllerProvider).equipment, {
      Equipment.dumbbell,
    });
    c.setPlace(TrainingPlace.gym);
    expect(
      container.read(onboardingControllerProvider).equipment,
      OnboardingState.gymEquipment,
    );
  });

  test('equipment can be toggled on and off', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);

    c.toggleEquipment(Equipment.pullUpBar);
    expect(
      container.read(onboardingControllerProvider).equipment,
      contains(Equipment.pullUpBar),
    );
    c.toggleEquipment(Equipment.pullUpBar);
    expect(
      container.read(onboardingControllerProvider).equipment,
      isNot(contains(Equipment.pullUpBar)),
    );
  });

  test('activity level follows training days', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);

    c.setDays(2);
    expect(
      container.read(onboardingControllerProvider).activityLevel,
      ActivityLevel.light,
    );
    c.setDays(4);
    expect(
      container.read(onboardingControllerProvider).activityLevel,
      ActivityLevel.moderate,
    );
    c.setDays(6);
    expect(
      container.read(onboardingControllerProvider).activityLevel,
      ActivityLevel.active,
    );
  });

  test('fat loss is blocked for underweight users', () {
    final container = makeContainer();
    final c = container.read(onboardingControllerProvider.notifier);

    c.setHeight(175);
    c.setWeight(45); // BMI is about 14.7
    c.setGoal(Goal.loseFat);

    expect(container.read(onboardingControllerProvider).goalBlocked, isTrue);
    expect(container.read(onboardingPlanProvider), isNull);

    c.setGoal(Goal.gainMuscle);
    expect(container.read(onboardingControllerProvider).goalBlocked, isFalse);
    expect(container.read(onboardingPlanProvider), isNotNull);
  });

  test('the default answers produce the expected plan', () {
    final plan = buildOnboardingPlan(const OnboardingState());

    expect(plan.target.kcal, 2971);
    expect(plan.target.proteinG, 152);
    expect(plan.target.carbsG, 438);
    expect(plan.target.fatG, 68);

    expect(plan.program.splitType, SplitType.upperLower);
    expect(plan.program.days.length, 4);
    expect(plan.setup.training.physiqueId, 'classic_physique');
  });
}
