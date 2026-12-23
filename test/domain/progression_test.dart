import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/training/progression_engine.dart';
import 'package:flutter_test/flutter_test.dart';

ProgramExercise exercise({int repMin = 6, int repMax = 10}) => ProgramExercise(
  exerciseId: 'test_exercise',
  muscle: MuscleGroup.chest,
  isCompound: true,
  sets: 4,
  repMin: repMin,
  repMax: repMax,
  restSeconds: 120,
);

List<LoggedSet> sets(double kg, List<int> reps) => [
  for (var i = 0; i < reps.length; i++)
    LoggedSet(
      exerciseId: 'test_exercise',
      setNo: i + 1,
      weightKg: kg,
      reps: reps[i],
      completedAt: DateTime(2026, 12, 14, 10, i),
    ),
];

SetSuggestion suggest(
  List<LoggedSet> last, {
  Equipment equipment = Equipment.barbell,
  ProgramExercise? prescription,
}) {
  return suggestNextSet(
    prescription: prescription ?? exercise(),
    equipment: equipment,
    lastSets: last,
  );
}

void main() {
  test('no history: the first weight is left to the user', () {
    final s = suggest(const []);
    expect(s.weightKg, isNull);
    expect(s.reps, 8); // middle of 6-10
    expect(s.reason, SuggestionReason.firstTime);
  });

  test('every set at the top of the range: add weight, restart reps', () {
    final s = suggest(sets(60, [10, 10, 10, 10]));
    expect(s.weightKg, 62.5);
    expect(s.reps, 6);
    expect(s.reason, SuggestionReason.increaseWeight);
  });

  test('inside the range: same weight, one more rep than the weakest set', () {
    final s = suggest(sets(60, [8, 9, 8, 7]));
    expect(s.weightKg, 60);
    expect(s.reps, 8);
    expect(s.reason, SuggestionReason.addReps);
  });

  test('added reps never exceed the top of the range', () {
    final s = suggest(sets(60, [9, 9]));
    expect(s.reps, 10);
    expect(s.reason, SuggestionReason.addReps);
  });

  test(
    'one weak set: repeat the weight and aim for the bottom of the range',
    () {
      final s = suggest(sets(60, [5, 6, 6, 6]));
      expect(s.weightKg, 60);
      expect(s.reps, 6);
      expect(s.reason, SuggestionReason.repeat);
    },
  );

  test('every set below the range: lower the weight one step', () {
    final s = suggest(sets(60, [5, 4, 5]));
    expect(s.weightKg, 57.5);
    expect(s.reps, 6);
    expect(s.reason, SuggestionReason.reduceWeight);
  });

  test('a single weak set is only repeated, not reduced', () {
    final s = suggest(sets(60, [4]));
    expect(s.reason, SuggestionReason.repeat);
    expect(s.weightKg, 60);
  });

  test('warm-up sets are ignored', () {
    final last = [
      ...sets(40, [10]),
      ...sets(60, [10, 10, 10]),
    ];
    final s = suggest(last);
    expect(s.weightKg, 62.5);
    expect(s.reason, SuggestionReason.increaseWeight);
  });

  test('dumbbells move in 2 kg steps', () {
    final s = suggest(
      sets(20, [15, 15, 15]),
      equipment: Equipment.dumbbell,
      prescription: exercise(repMin: 10, repMax: 15),
    );
    expect(s.weightKg, 22);
    expect(s.reps, 10);
  });

  test('bodyweight work at the top of the range starts adding load', () {
    final s = suggest(sets(0, [10, 10, 10]), equipment: Equipment.pullUpBar);
    expect(s.weightKg, 2.5);
    expect(s.reason, SuggestionReason.increaseWeight);
  });

  test('the weight never goes below zero', () {
    final s = suggest(sets(0, [3, 3]), equipment: Equipment.pullUpBar);
    expect(s.weightKg, 0);
    expect(s.reason, SuggestionReason.reduceWeight);
  });

  test('RIR 0 holds reps steady when targetRir >= 2', () {
    final failureSets = [
      for (var i = 0; i < 3; i++)
        LoggedSet(
          exerciseId: 'test_exercise',
          setNo: i + 1,
          weightKg: 60,
          reps: 8,
          rir: 0,
          completedAt: DateTime(2026, 12, 14, 10, i),
        ),
    ];
    final s = suggest(failureSets);
    expect(s.weightKg, 60);
    expect(s.reps, 8);
    expect(s.reason, SuggestionReason.repeat);
  });

  test('calculateBarbellPlates computes per-side plates', () {
    final b = calculateBarbellPlates(87.5);
    expect(b.platesPerSide, [20.0, 10.0, 2.5, 1.25]);
    expect(b.achievedTotalKg, 87.5);
    expect(calculateBarbellPlates(20).platesPerSide, isEmpty);
  });

  test('shouldSuggestDeload triggers at >= 18 sessions in 28 days', () {
    final now = DateTime(2026, 12, 24, 12);
    final sessions = [
      for (var i = 0; i < 18; i++)
        WorkoutSession(
          id: 's$i',
          startedAt: now.subtract(Duration(days: i + 1)),
          endedAt: now
              .subtract(Duration(days: i + 1))
              .add(const Duration(minutes: 45)),
        ),
    ];
    expect(shouldSuggestDeload(sessions, now: now), isTrue);
    expect(shouldSuggestDeload(sessions.take(10).toList(), now: now), isFalse);
  });
}
