import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/features/sync/application/sync_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('userSetupToCloudMap and userSetupFromCloudMap round-trip all fields', () {
    const original = UserSetup(
      profile: UserProfile(
        sex: Sex.female,
        age: 29,
        heightCm: 168,
        weightKg: 61.5,
        bodyFatPct: 21.0,
        activityLevel: ActivityLevel.veryActive,
        goal: Goal.loseFat,
      ),
      training: TrainingPreferences(
        experience: ExperienceLevel.advanced,
        daysPerWeek: 5,
        maxSessionMinutes: 75,
        equipment: {Equipment.dumbbell, Equipment.cable},
        physiqueId: 'hourglass',
      ),
    );

    final cloud = userSetupToCloudMap(original);
    final restored = userSetupFromCloudMap(cloud);

    expect(restored, isNotNull);
    expect(restored!.profile.sex, Sex.female);
    expect(restored.profile.age, 29);
    expect(restored.profile.heightCm, 168);
    expect(restored.profile.weightKg, 61.5);
    expect(restored.profile.bodyFatPct, 21.0);
    expect(restored.profile.activityLevel, ActivityLevel.veryActive);
    expect(restored.profile.goal, Goal.loseFat);
    expect(restored.training.experience, ExperienceLevel.advanced);
    expect(restored.training.daysPerWeek, 5);
    expect(restored.training.maxSessionMinutes, 75);
    expect(
      restored.training.equipment,
      {Equipment.dumbbell, Equipment.cable},
    );
    expect(restored.training.physiqueId, 'hourglass');
  });

  test('userSetupFromCloudMap handles legacy/corrupted values safely', () {
    final restored = userSetupFromCloudMap({
      'profile': {
        'sex': 'unknown_sex',
        'goal': 'legacy_goal',
        'activityLevel': 'bad_activity',
        'heightCm': 180,
        'weightKg': 80,
      },
      'training': {
        'experience': 'bad_exp',
        'daysPerWeek': 99,
        'maxSessionMinutes': 10,
        'equipment': ['dumbbell', 'unknown_gear', 123],
      },
    });

    expect(restored, isNotNull);
    expect(restored!.profile.sex, Sex.male);
    expect(restored.profile.goal, Goal.gainMuscle);
    expect(restored.profile.activityLevel, ActivityLevel.moderate);
    expect(restored.training.experience, ExperienceLevel.beginner);
    expect(restored.training.daysPerWeek, 6);
    expect(restored.training.maxSessionMinutes, 30);
    expect(restored.training.equipment, {Equipment.dumbbell});
    expect(restored.training.physiqueId, 'athletic');
  });

  test('userSetupFromCloudMap returns null when profile map is missing', () {
    expect(userSetupFromCloudMap({}), isNull);
  });

  test('formatDateKey and parseDateKey are timezone-safe round-trips', () {
    final date = DateTime(2026, 12, 24, 23, 45);
    final key = formatDateKey(date);
    expect(key, '2026-12-24');
    expect(parseDateKey(key), DateTime(2026, 12, 24));
    expect(parseDateKey('invalid'), isNull);
    expect(parseDateKey('2026-13-01'), isNull);
  });

  test('foodLogToCloudMap and foodLogFromCloudMap round-trip and skip deleted', () {
    final now = DateTime(2026, 12, 24, 12);
    final row = FoodLogRow(
      id: 'fl_1',
      loggedOn: DateTime(2026, 12, 24),
      meal: MealType.dinner,
      foodId: 'oats',
      name: 'Yulaf',
      grams: 80,
      kcal: 311.2,
      proteinG: 13.5,
      carbsG: 52.8,
      fatG: 5.5,
      createdAt: now,
      updatedAt: now,
      syncState: 'pending',
    );
    final map = foodLogToCloudMap(row);
    expect(map['loggedOnDate'], '2026-12-24');
    final companion = foodLogFromCloudMap('fl_1', map);
    expect(companion, isNotNull);
    expect(companion!.loggedOn.value, DateTime(2026, 12, 24));
    expect(companion.meal.value, MealType.dinner);

    expect(
      foodLogFromCloudMap('fl_1', {...map, 'deletedAt': now.toIso8601String()}),
      isNull,
    );
  });

  test('workoutSetsToCloudList and workoutSetsFromCloudList round-trip', () {
    final now = DateTime(2026, 12, 24, 12);
    final sets = [
      LoggedSet(
        id: 's1',
        exerciseId: 'bench_press',
        setNo: 1,
        weightKg: 80,
        reps: 8,
        rir: 2,
        completedAt: now,
      ),
    ];
    final list = workoutSetsToCloudList(sets);
    final restored = workoutSetsFromCloudList(list);
    expect(restored, hasLength(1));
    expect(restored.first.exerciseId, 'bench_press');
    expect(restored.first.rir, 2);
  });

  test('workoutSessionFromCloudMap restores session + sets and skips deleted', () {
    final started = DateTime(2026, 12, 24, 10);
    final ended = DateTime(2026, 12, 24, 11);
    final restored = workoutSessionFromCloudMap('w1', {
      'startedAt': started.toIso8601String(),
      'endedAt': ended.toIso8601String(),
      'sets': [
        {
          'id': 'set1',
          'exerciseId': 'squat',
          'setNo': 1,
          'weightKg': 100,
          'reps': 5,
          'rir': 2,
          'completedAt': started.toIso8601String(),
        },
      ],
    });
    expect(restored, isNotNull);
    expect(restored!.session.id.value, 'w1');
    expect(restored.sets, hasLength(1));
    expect(restored.sets.first.exerciseId.value, 'squat');

    expect(
      workoutSessionFromCloudMap('w2', {
        'startedAt': started.toIso8601String(),
        'deletedAt': ended.toIso8601String(),
      }),
      isNull,
    );
  });
}
