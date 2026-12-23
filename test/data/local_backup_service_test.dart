import 'package:ascendfit/data/backup/local_backup_service.dart';
import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/repositories/measurement_repository_impl.dart';
import 'package:ascendfit/data/repositories/profile_repository_impl.dart';
import 'package:ascendfit/data/repositories/program_repository_impl.dart';
import 'package:ascendfit/data/repositories/workout_repository_impl.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  final now = DateTime(2026, 12, 24, 12);

  AppDatabase openDb() => AppDatabase(NativeDatabase.memory());

  Future<void> seedBasic(AppDatabase db) async {
    await ProfileRepositoryImpl(db, now: () => now).saveSetup(
      const UserSetup(
        profile: UserProfile(
          sex: Sex.male,
          age: 26,
          heightCm: 178,
          weightKg: 76,
          activityLevel: ActivityLevel.moderate,
          goal: Goal.gainMuscle,
        ),
        training: TrainingPreferences(
          experience: ExperienceLevel.intermediate,
          daysPerWeek: 4,
          maxSessionMinutes: 60,
          equipment: {Equipment.dumbbell, Equipment.barbell},
          physiqueId: 'classic_physique',
        ),
      ),
    );
    await MeasurementRepositoryImpl(db, now: () => now).add(
      BodyMeasurement(measuredAt: now, weightKg: 76.5),
    );
    final program = generateProgram(
      daysPerWeek: 4,
      experience: ExperienceLevel.intermediate,
      physique: PhysiqueGoals.classic,
      equipment: Equipment.values.toSet(),
      maxSessionMinutes: 60,
    );
    await ProgramRepositoryImpl(db, now: () => now).saveActiveProgram(program);
    final workoutRepo = WorkoutRepositoryImpl(db, now: () => now);
    final sessionId = await workoutRepo.startSession(dayIndex: 0);
    await workoutRepo.logSet(
      sessionId,
      LoggedSet(
        exerciseId: program.days.first.exercises.first.exerciseId,
        setNo: 1,
        weightKg: 60,
        reps: 8,
        completedAt: now,
      ),
    );
    await workoutRepo.finishSession(sessionId);
  }

  test('exports and restores full database in replace mode', () async {
    final source = openDb();
    addTearDown(source.close);
    await seedBasic(source);

    final backupJson = await LocalBackupService(
      source,
      now: () => now,
    ).exportJson();

    final target = openDb();
    addTearDown(target.close);
    final targetService = LocalBackupService(target, now: () => now);

    final summary = targetService.inspectJson(backupJson);
    expect(summary.schemaVersion, LocalBackupService.currentSchemaVersion);
    expect(summary.tableCounts['profiles'], 1);
    expect(summary.tableCounts['bodyMeasurements'], 1);
    expect(summary.tableCounts['programs'], 1);
    expect(summary.tableCounts['workoutSessions'], 1);
    expect(summary.tableCounts['workoutSets'], 1);

    await targetService.restoreJson(
      backupJson,
      mode: BackupRestoreMode.replace,
    );

    final restoredSetup = await ProfileRepositoryImpl(
      target,
      now: () => now,
    ).getSetup();
    expect(restoredSetup, isNotNull);
    expect(restoredSetup!.profile.weightKg, 76);

    final restoredProgram = await ProgramRepositoryImpl(
      target,
      now: () => now,
    ).getActiveProgram();
    expect(restoredProgram, isNotNull);
    expect(restoredProgram!.days.length, 4);

    final sessions = await WorkoutRepositoryImpl(
      target,
      now: () => now,
    ).getRecentSessions();
    expect(sessions, hasLength(1));
  });

  test('merge mode preserves existing local records', () async {
    final source = openDb();
    addTearDown(source.close);
    await seedBasic(source);
    final backupJson = await LocalBackupService(
      source,
      now: () => now,
    ).exportJson();

    final target = openDb();
    addTearDown(target.close);
    await MeasurementRepositoryImpl(target, now: () => now).add(
      BodyMeasurement(
        measuredAt: now.add(const Duration(days: 1)),
        weightKg: 77.0,
      ),
    );

    await LocalBackupService(target, now: () => now).restoreJson(
      backupJson,
      mode: BackupRestoreMode.merge,
    );

    final allMeasurements = await MeasurementRepositoryImpl(
      target,
      now: () => now,
    ).getAll();
    expect(allMeasurements, hasLength(2));
  });

  test('rejects unsupported schemaVersion or malformed JSON', () async {
    final db = openDb();
    addTearDown(db.close);
    final service = LocalBackupService(db, now: () => now);

    expect(
      () => service.inspectJson('not-json'),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => service.inspectJson('{"schemaVersion": 999, "tables": {}}'),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => service.restoreJson('{"schemaVersion": 1, "tables": "bad"}'),
      throwsA(isA<BackupFormatException>()),
    );
  });
}
