import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/repositories/workout_repository_impl.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:ascendfit/domain/training/progression_engine.dart';
import 'package:ascendfit/features/workout/application/active_workout_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late WorkoutRepositoryImpl repo;
  late ProgramDay day;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = WorkoutRepositoryImpl(db);
    final program = generateProgram(
      daysPerWeek: 4,
      experience: ExperienceLevel.intermediate,
      physique: PhysiqueGoals.classic,
      equipment: Equipment.values.toSet(),
      maxSessionMinutes: 75,
    );
    day = program.days.first;
  });

  tearDown(() async {
    await db.close();
  });

  ActiveWorkoutController make({String? resume}) => ActiveWorkoutController(
    repository: repo,
    day: day,
    resumeSessionId: resume,
  );

  test('init starts a session on the first exercise', () async {
    final c = make();
    expect(c.loading, isTrue);
    await c.init();

    expect(c.loading, isFalse);
    expect(c.error, isNull);
    expect(c.sessionId, isNotNull);
    expect(c.currentIndex, 0);
    expect(c.totalSets, 0);
    expect(await repo.getActiveSession(), isNotNull);
  });

  test('sets are numbered and counted', () async {
    final c = make();
    await c.init();
    final id = c.current.exerciseId;

    await c.logSet(weightKg: 60, reps: 8, rir: 2);
    await c.logSet(weightKg: 60, reps: 7, rir: 1);

    expect(c.setsFor(id).map((s) => s.setNo), [1, 2]);
    expect(c.setsFor(id).map((s) => s.rir), [2, 1]);
    expect(c.totalSets, 2);
    expect(c.volumeKg, 60 * 8 + 60 * 7);
  });

  test('replaceCurrentExercise swaps exercise without losing session', () async {
    final c = make();
    await c.init();
    final oldId = c.current.exerciseId;
    await c.replaceCurrentExercise('dumbbell_bench_press');

    expect(c.current.exerciseId, 'dumbbell_bench_press');
    expect(c.current.exerciseId, isNot(oldId));
  });

  test('resuming reconciles swapped exercise from logged sets', () async {
    final c1 = make();
    await c1.init();
    final altId = alternativeExercises(
      exerciseId: c1.current.exerciseId,
      equipment: Equipment.values.toSet(),
    ).first.id;
    await c1.replaceCurrentExercise(altId);
    await c1.logSet(weightKg: 30, reps: 10);

    final c2 = make(resume: c1.sessionId);
    await c2.init();
    expect(c2.exercises.first.exerciseId, altId);
    expect(c2.setsFor(altId), hasLength(1));
  });

  test('undo removes the last set', () async {
    final c = make();
    await c.init();
    await c.logSet(weightKg: 60, reps: 8);
    await c.logSet(weightKg: 60, reps: 7);

    await c.undoLastSet();

    expect(c.setsFor(c.current.exerciseId).length, 1);
    expect(c.setsFor(c.current.exerciseId).first.reps, 8);
  });

  test('later sets repeat the weight just lifted', () async {
    final c = make();
    await c.init();

    expect(c.nextTarget(c.current).weightKg, isNull); // no history yet
    await c.logSet(weightKg: 60, reps: 8);
    expect(c.nextTarget(c.current).weightKg, 60);
  });

  test('a finished workout drives the next suggestion', () async {
    final first = make();
    await first.init();
    final exercise = first.current;
    for (var i = 0; i < exercise.sets; i++) {
      await first.logSet(weightKg: 60, reps: exercise.repMax);
    }
    await first.finish();
    expect(await repo.getActiveSession(), isNull);

    final second = make();
    await second.init();
    final suggestion = second.suggestionFor(second.current);
    final step = ProgressionRules.increment(
      second.equipmentOf(second.current.exerciseId),
    );

    expect(suggestion.reason, SuggestionReason.increaseWeight);
    expect(suggestion.weightKg, 60 + step);
    expect(second.previousFor(exercise.exerciseId).length, exercise.sets);
  });

  test('resuming keeps the session and the logged sets', () async {
    final first = make();
    await first.init();
    await first.logSet(weightKg: 60, reps: 8);
    final id = first.sessionId!;

    final resumed = make(resume: id);
    await resumed.init();

    expect(resumed.sessionId, id);
    expect(resumed.totalSets, 1);
    expect(resumed.currentIndex, 0);
  });

  test('resuming jumps to the first exercise that is not finished', () async {
    final first = make();
    await first.init();
    final exercise = first.current;
    for (var i = 0; i < exercise.sets; i++) {
      await first.logSet(weightKg: 60, reps: 8);
    }

    final resumed = make(resume: first.sessionId);
    await resumed.init();
    expect(resumed.currentIndex, 1);
  });

  test('goTo stays inside the exercise list', () async {
    final c = make();
    await c.init();
    c.goTo(99);
    expect(c.currentIndex, c.exercises.length - 1);
    expect(c.isLastExercise, isTrue);
    c.goTo(-5);
    expect(c.currentIndex, 0);
  });

  test('discard hides the session', () async {
    final c = make();
    await c.init();
    await c.logSet(weightKg: 60, reps: 8);
    await c.discard();

    expect(await repo.getActiveSession(), isNull);
  });
}
