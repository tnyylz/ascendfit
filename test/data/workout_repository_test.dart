import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/repositories/program_repository_impl.dart';
import 'package:ascendfit/data/repositories/workout_repository_impl.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late WorkoutRepositoryImpl repo;
  late DateTime clock;

  DateTime tick() {
    clock = clock.add(const Duration(seconds: 1));
    return clock;
  }

  LoggedSet set(String exercise, int no, double kg, int reps) => LoggedSet(
    exerciseId: exercise,
    setNo: no,
    weightKg: kg,
    reps: reps,
    completedAt: DateTime(2026, 12, 14, 10, no),
  );

  setUp(() {
    clock = DateTime(2026, 12, 14, 9);
    db = AppDatabase(NativeDatabase.memory());
    repo = WorkoutRepositoryImpl(db, now: tick);
  });

  tearDown(() async {
    await db.close();
  });

  test('a started session is the active one', () async {
    expect(await repo.getActiveSession(), isNull);

    final id = await repo.startSession();
    final active = (await repo.getActiveSession())!;
    expect(active.id, id);
    expect(active.isFinished, isFalse);
    expect(active.sets, isEmpty);
  });

  test('logged sets come back in order with the volume', () async {
    final id = await repo.startSession();
    await repo.logSet(id, set('bench', 1, 60, 10));
    await repo.logSet(id, set('bench', 2, 60, 8));

    final session = (await repo.getSession(id))!;
    expect(session.sets.map((s) => s.reps), [10, 8]);
    expect(session.volumeKg, 60 * 10 + 60 * 8);
  });

  test('finishing a session makes it inactive and records the end', () async {
    final id = await repo.startSession();
    await repo.finishSession(id);

    expect(await repo.getActiveSession(), isNull);
    final session = (await repo.getSession(id))!;
    expect(session.isFinished, isTrue);
    expect(session.duration, isNotNull);
    expect((await repo.getRecentSessions()).length, 1);
  });

  test('a deleted set disappears', () async {
    final id = await repo.startSession();
    await repo.logSet(id, set('bench', 1, 60, 10));
    await repo.logSet(id, set('bench', 2, 60, 9));

    final first = (await repo.getSession(id))!.sets.first;
    await repo.deleteSet(first.id!);

    final left = (await repo.getSession(id))!.sets;
    expect(left.length, 1);
    expect(left.first.reps, 9);
  });

  test('a discarded session and its sets are hidden', () async {
    final id = await repo.startSession();
    await repo.logSet(id, set('bench', 1, 60, 10));
    await repo.discardSession(id);

    expect(await repo.getSession(id), isNull);
    expect(await repo.getActiveSession(), isNull);
  });

  test(
    'last performance uses the latest finished session with the exercise',
    () async {
      final first = await repo.startSession();
      await repo.logSet(first, set('bench', 1, 60, 8));
      await repo.logSet(first, set('squat', 1, 100, 5));
      await repo.finishSession(first);

      final second = await repo.startSession();
      await repo.logSet(second, set('bench', 1, 62.5, 6));
      await repo.logSet(second, set('bench', 2, 62.5, 6));
      await repo.finishSession(second);

      // an unfinished session must not count
      final third = await repo.startSession();
      await repo.logSet(third, set('bench', 1, 100, 1));

      final bench = await repo.getLastPerformance('bench');
      expect(bench.map((s) => s.weightKg), [62.5, 62.5]);

      final squat = await repo.getLastPerformance('squat');
      expect(squat.single.weightKg, 100);

      expect(await repo.getLastPerformance('deadlift'), isEmpty);
    },
  );

  test('a session can be linked to a day of the active program', () async {
    final program = generateProgram(
      daysPerWeek: 4,
      experience: ExperienceLevel.intermediate,
      physique: PhysiqueGoals.classic,
      equipment: Equipment.values.toSet(),
      maxSessionMinutes: 75,
    );
    await ProgramRepositoryImpl(db, now: tick).saveActiveProgram(program);

    final linked = await repo.startSession(dayIndex: 2);
    expect((await repo.getSession(linked))!.dayIndex, 2);
    await repo.finishSession(linked);

    final free = await repo.startSession();
    expect((await repo.getSession(free))!.dayIndex, isNull);
  });
}
