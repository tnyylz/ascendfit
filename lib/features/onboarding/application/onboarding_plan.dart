import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/program_generator.dart';

import 'onboarding_state.dart';

/// The result of onboarding: what gets shown on the summary and saved.
class OnboardingPlan {
  const OnboardingPlan({
    required this.setup,
    required this.target,
    required this.program,
  });

  final UserSetup setup;
  final NutritionTarget target;
  final WorkoutProgram program;
}

/// Pure function. Throws InvalidProfileException for unsafe input.
OnboardingPlan buildOnboardingPlan(OnboardingState state) {
  final setup = state.setup;
  final target = calculateNutritionTarget(setup.profile);
  final physique =
      PhysiqueGoals.byId(state.physiqueId) ?? PhysiqueGoals.generalFitness;
  final program = generateProgram(
    daysPerWeek: state.daysPerWeek,
    experience: state.experience,
    physique: physique,
    equipment: state.equipment,
    maxSessionMinutes: state.sessionMinutes,
  );
  return OnboardingPlan(setup: setup, target: target, program: program);
}
