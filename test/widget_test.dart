import 'package:ascendfit/app.dart';
import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/repositories/nutrition_repository.dart';
import 'package:ascendfit/domain/repositories/profile_repository.dart';
import 'package:ascendfit/domain/repositories/program_repository.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeProfileRepository implements ProfileRepository {
  UserSetup? saved;

  @override
  Future<UserSetup?> getSetup() async => saved;

  @override
  Future<void> saveSetup(UserSetup setup) async => saved = setup;
}

class FakeNutritionRepository implements NutritionRepository {
  NutritionTarget? saved;

  @override
  Future<NutritionTarget?> getLatestTarget() async => saved;

  @override
  Future<void> saveTarget(NutritionTarget target) async => saved = target;
}

class FakeProgramRepository implements ProgramRepository {
  WorkoutProgram? saved;

  @override
  Future<WorkoutProgram?> getActiveProgram() async => saved;

  @override
  Future<void> saveActiveProgram(WorkoutProgram program, {String? name}) async {
    saved = program;
  }
}

void main() {
  testWidgets('a new user goes through onboarding and lands on home',
      (tester) async {
    // A 393 x 884 phone at 3x pixel density, like the design.
    tester.view.physicalSize = const Size(1179, 2652);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    final profiles = FakeProfileRepository();
    final nutrition = FakeNutritionRepository();
    final programs = FakeProgramRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(profiles),
          nutritionRepositoryProvider.overrideWithValue(nutrition),
          programRepositoryProvider.overrideWithValue(programs),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tapText(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    // Welcome
    expect(find.text(AppStrings.welcomeTitle), findsOneWidget);
    await tapText(AppStrings.start);

    // 1/5 body info
    expect(find.text(AppStrings.bodyTitle), findsOneWidget);
    await tapText(AppStrings.next);

    // 2/5 goal
    expect(find.text(AppStrings.goalTitle), findsOneWidget);
    await tapText(AppStrings.next);

    // 3/5 physique
    expect(find.text(AppStrings.physiqueTitle), findsOneWidget);
    await tapText(AppStrings.next);

    // 4/5 schedule
    expect(find.text(AppStrings.scheduleTitle), findsOneWidget);
    await tapText(AppStrings.next);

    // 5/5 summary
    expect(find.text(AppStrings.summaryTitle), findsOneWidget);
    expect(find.text(AppStrings.dailyTarget), findsOneWidget);
    expect(find.text(AppStrings.weeklyProgram), findsOneWidget);
    await tapText(AppStrings.startPlan);

    // Everything was saved
    expect(profiles.saved, isNotNull);
    expect(nutrition.saved!.kcal, 2971);
    expect(programs.saved!.days.length, 4);

    // The gate switched to the home screen
    expect(find.text(AppStrings.homeSavedPlan), findsOneWidget);
    expect(find.text(AppStrings.welcomeTitle), findsNothing);
  });

  testWidgets('a returning user goes straight to home', (tester) async {
    tester.view.physicalSize = const Size(1179, 2652);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    // Run onboarding once to get realistic saved data.
    final profiles = FakeProfileRepository();
    final nutrition = FakeNutritionRepository();
    final programs = FakeProgramRepository();

    Widget app() => ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(profiles),
            nutritionRepositoryProvider.overrideWithValue(nutrition),
            programRepositoryProvider.overrideWithValue(programs),
          ],
          child: const App(),
        );

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    for (final label in [
      AppStrings.start,
      AppStrings.next,
      AppStrings.next,
      AppStrings.next,
      AppStrings.next,
      AppStrings.startPlan,
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    // "Restart" the app with the saved data
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homeSavedPlan), findsOneWidget);
    expect(find.text(AppStrings.welcomeTitle), findsNothing);
  });
}
