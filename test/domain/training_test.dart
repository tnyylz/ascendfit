import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/exercise_catalog.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:ascendfit/domain/training/volume_rules.dart';
import 'package:flutter_test/flutter_test.dart';

final gym = Equipment.values.toSet();
final home = {Equipment.dumbbell, Equipment.pullUpBar};

WorkoutProgram build({
  int days = 4,
  ExperienceLevel level = ExperienceLevel.intermediate,
  PhysiqueGoal physique = PhysiqueGoals.classic,
  Set<Equipment>? equipment,
  int minutes = 75,
}) {
  return generateProgram(
    daysPerWeek: days,
    experience: level,
    physique: physique,
    equipment: equipment ?? gym,
    maxSessionMinutes: minutes,
  );
}

int totalSets(WorkoutProgram p) => p.weeklySets.values.fold(0, (a, b) => a + b);

void main() {
  group('Split selection', () {
    test('matches the number of training days', () {
      const expected = {
        2: SplitType.fullBody,
        3: SplitType.fullBody,
        4: SplitType.upperLower,
        5: SplitType.upperLowerPushPullLegs,
        6: SplitType.pushPullLegs,
      };
      for (final entry in expected.entries) {
        final p = build(days: entry.key);
        expect(p.splitType, entry.value);
        expect(p.days.length, entry.key);
      }
    });

    test('rejects unsupported day counts', () {
      expect(() => build(days: 1), throwsArgumentError);
      expect(() => build(days: 7), throwsArgumentError);
    });

    test('rejects too short sessions', () {
      expect(
        () => build(minutes: VolumeRules.minSessionMinutes - 1),
        throwsArgumentError,
      );
    });
  });

  group('Program invariants', () {
    test('every day has exercises and valid set counts', () {
      for (var days = 2; days <= 6; days++) {
        for (final level in ExperienceLevel.values) {
          for (final minutes in [45, 75, 120]) {
            final p = build(days: days, level: level, minutes: minutes);
            for (final day in p.days) {
              expect(day.exercises, isNotEmpty);
              for (final e in day.exercises) {
                expect(e.sets, inInclusiveRange(2, 5));
                expect(e.repMin, lessThan(e.repMax));
              }
            }
          }
        }
      }
    });

    test('no exercise appears twice in a day', () {
      final p = build(days: 6);
      for (final day in p.days) {
        final ids = day.exercises.map((e) => e.exerciseId).toList();
        expect(ids.toSet().length, ids.length);
      }
    });

    test('session length is respected or a warning is raised', () {
      for (final minutes in [45, 60, 90]) {
        final p = build(minutes: minutes);
        for (final day in p.days) {
          final ok =
              day.estimatedMinutes <= minutes ||
              p.warnings.contains(ProgramWarning.sessionStillTooLong);
          expect(ok, isTrue);
        }
      }
    });

    test('is deterministic', () {
      List<String> ids(WorkoutProgram p) => [
        for (final d in p.days)
          for (final e in d.exercises) '${d.index}:${e.exerciseId}:${e.sets}',
      ];
      expect(ids(build()), ids(build()));
    });
  });

  group('Equipment', () {
    test('only uses available equipment', () {
      final p = build(equipment: home);
      final allowed = {...home, Equipment.bodyweight};
      for (final day in p.days) {
        for (final e in day.exercises) {
          final ex = ExerciseCatalog.byId[e.exerciseId]!;
          expect(allowed.contains(ex.equipment), isTrue);
        }
      }
    });

    test('dumbbells alone are enough to cover every muscle', () {
      for (var days = 2; days <= 6; days++) {
        final p = build(days: days, equipment: {Equipment.dumbbell});
        expect(p.warnings, isNot(contains(ProgramWarning.noExerciseAvailable)));
      }
    });

    test('empty equipment set falls back to bodyweight exercises only', () {
      final p = build(days: 4, equipment: const <Equipment>{});
      final totalExercises = p.days.fold<int>(
        0,
        (sum, d) => sum + d.exercises.length,
      );
      expect(totalExercises, greaterThan(0));
      for (final day in p.days) {
        for (final e in day.exercises) {
          final ex = ExerciseCatalog.byId[e.exerciseId]!;
          expect(ex.equipment, Equipment.bodyweight);
        }
      }
    });
  });

  group('Volume and physique', () {
    test('shorter sessions mean less volume and a warning', () {
      final short = build(minutes: 45);
      final long = build(minutes: 120);
      expect(totalSets(short), lessThan(totalSets(long)));
      expect(short.warnings, contains(ProgramWarning.volumeReducedForTime));
      expect(
        long.warnings,
        isNot(contains(ProgramWarning.volumeReducedForTime)),
      );
    });

    test('priority muscles get more volume', () {
      final classic = build(physique: PhysiqueGoals.classic, minutes: 150);
      final general = build(
        physique: PhysiqueGoals.generalFitness,
        minutes: 150,
      );
      expect(
        classic.weeklySets[MuscleGroup.sideDelts]!,
        greaterThan(general.weeklySets[MuscleGroup.sideDelts]!),
      );
    });

    test('higher experience means more volume', () {
      final beginner = build(level: ExperienceLevel.beginner, minutes: 150);
      final advanced = build(level: ExperienceLevel.advanced, minutes: 150);
      expect(totalSets(advanced), greaterThan(totalSets(beginner)));
    });

    test('same muscle uses different exercises on different days', () {
      final p = build(minutes: 150);
      Set<String> chestIds(ProgramDay d) => {
        for (final e in d.exercises)
          if (e.muscle == MuscleGroup.chest) e.exerciseId,
      };
      // days 0 and 2 are the two upper days
      expect(chestIds(p.days[0]), isNot(equals(chestIds(p.days[2]))));
    });

    test('produces unique volumeReducedForTime and sessionStillTooLong warnings', () {
      final p = build(
        days: 2,
        level: ExperienceLevel.advanced,
        minutes: VolumeRules.minSessionMinutes,
      );
      expect(
        p.warnings.where((w) => w == ProgramWarning.volumeReducedForTime),
        hasLength(1),
      );
      expect(
        p.warnings.where((w) => w == ProgramWarning.sessionStillTooLong),
        hasLength(1),
      );
    });
  });

  group('Exclusions and alternatives', () {
    test('excludedExerciseIds are omitted from generated program', () {
      final baseline = build(days: 4);
      final firstId = baseline.days.first.exercises.first.exerciseId;

      final updated = generateProgram(
        daysPerWeek: 4,
        experience: ExperienceLevel.intermediate,
        physique: PhysiqueGoals.classic,
        equipment: gym,
        maxSessionMinutes: 75,
        excludedExerciseIds: {firstId},
      );

      final allIds = {
        for (final d in updated.days)
          for (final e in d.exercises) e.exerciseId,
      };
      expect(allIds, isNot(contains(firstId)));
    });

    test('excluding all exercises for a muscle raises noExerciseAvailable', () {
      final chestIds = {
        for (final e in ExerciseCatalog.all)
          if (e.primary == MuscleGroup.chest) e.id,
      };
      final p = generateProgram(
        daysPerWeek: 4,
        experience: ExperienceLevel.intermediate,
        physique: PhysiqueGoals.classic,
        equipment: gym,
        maxSessionMinutes: 75,
        excludedExerciseIds: chestIds,
      );
      expect(p.warnings, contains(ProgramWarning.noExerciseAvailable));
    });

    test('alternativeExercises returns compatible same-muscle swaps', () {
      final bench = ExerciseCatalog.all.firstWhere(
        (e) => e.primary == MuscleGroup.chest && e.equipment == Equipment.barbell,
      );
      final alts = alternativeExercises(
        exerciseId: bench.id,
        equipment: {Equipment.dumbbell},
      );
      expect(alts, isNotEmpty);
      expect(alts.every((e) => e.id != bench.id), isTrue);
      expect(alts.every((e) => e.primary == MuscleGroup.chest), isTrue);
      expect(
        alts.every(
          (e) =>
              e.equipment == Equipment.dumbbell ||
              e.equipment == Equipment.bodyweight,
        ),
        isTrue,
      );
    });
  });
}
