import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/repositories/nutrition_repository_impl.dart';
import 'package:ascendfit/data/repositories/profile_repository_impl.dart';
import 'package:ascendfit/data/repositories/program_repository_impl.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 12, 24, 12);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('ProfileRepositoryImpl skips unknown/empty equipment CSV values', () async {
    await db.into(db.profiles).insert(
      ProfilesCompanion.insert(
        id: 'local',
        birthYear: 1998,
        sex: Sex.male,
        heightCm: 178,
        weightKg: 76,
        activityLevel: ActivityLevel.moderate,
        goal: Goal.gainMuscle,
        experience: ExperienceLevel.intermediate,
        daysPerWeek: 4,
        maxSessionMinutes: 60,
        equipment: 'dumbbell,unknown_gear,,barbell',
        physiqueId: 'classic',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final setup = await ProfileRepositoryImpl(db, now: () => now).getSetup();
    expect(setup, isNotNull);
    expect(setup!.training.equipment, {Equipment.dumbbell, Equipment.barbell});
  });

  test('NutritionRepositoryImpl skips unknown/empty warning CSV values', () async {
    await db.into(db.nutritionTargets).insert(
      NutritionTargetsCompanion.insert(
        id: 't1',
        validFrom: now,
        kcal: 1500,
        proteinG: 140,
        carbsG: 120,
        fatG: 50,
        bmr: 1600,
        tdee: 2200,
        warnings: const Value('calorieFloorApplied,legacy_warn,,carbsTooLow'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final target = await NutritionRepositoryImpl(db, now: () => now).getLatestTarget();
    expect(target, isNotNull);
    expect(target!.warnings, [
      NutritionWarning.calorieFloorApplied,
      NutritionWarning.carbsTooLow,
    ]);
  });

  test('ProgramRepositoryImpl skips unknown/empty warning CSV values', () async {
    await db.into(db.programs).insert(
      ProgramsCompanion.insert(
        id: 'p1',
        name: 'program',
        splitType: SplitType.upperLower,
        warnings: const Value('volumeReducedForTime,corrupt_warn,,sessionStillTooLong'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    final program = await ProgramRepositoryImpl(db, now: () => now).getActiveProgram();
    expect(program, isNotNull);
    expect(program!.warnings, [
      ProgramWarning.volumeReducedForTime,
      ProgramWarning.sessionStillTooLong,
    ]);
  });
}
