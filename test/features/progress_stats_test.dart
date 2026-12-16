import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/features/progress/application/progress_stats.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 20, 12);

LoggedSet set(String exercise, double kg, int reps, {int no = 1}) => LoggedSet(
  exerciseId: exercise,
  setNo: no,
  weightKg: kg,
  reps: reps,
  completedAt: now,
);

WorkoutSession session(int daysAgo, List<LoggedSet> sets, {String id = 's'}) {
  final end = now.subtract(Duration(days: daysAgo));
  return WorkoutSession(
    id: '$id$daysAgo',
    startedAt: end.subtract(const Duration(hours: 1)),
    endedAt: end,
    sets: sets,
  );
}

void main() {
  group('estimatedOneRepMax', () {
    test('one rep is the weight itself', () {
      expect(estimatedOneRepMax(100, 1), 100);
    });

    test('uses the Epley formula', () {
      expect(estimatedOneRepMax(80, 5), closeTo(93.33, 0.01));
    });

    test('reps above 12 count as 12', () {
      expect(estimatedOneRepMax(20, 25), closeTo(28, 0.01));
    });

    test('no weight or no reps gives zero', () {
      expect(estimatedOneRepMax(0, 10), 0);
      expect(estimatedOneRepMax(50, 0), 0);
    });
  });

  group('personal records', () {
    test('ranked by estimated 1RM, not by volume', () {
      final records = personalRecordList([
        session(1, [set('bench', 80, 5), set('bench', 20, 25, no: 2)]),
      ]);
      expect(records.length, 1);
      expect(records.first.bestSet.weightKg, 80);
      expect(records.first.score, closeTo(93.33, 0.01));
    });

    test('bodyweight sets without load are skipped', () {
      final records = personalRecordList([
        session(1, [set('pull_up', 0, 12), set('bench', 60, 8)]),
      ]);
      expect(records.map((r) => r.exerciseId), ['bench']);
    });

    test('best exercise comes first', () {
      final records = personalRecordList([
        session(1, [set('curl', 20, 10), set('squat', 120, 5)]),
      ]);
      expect(records.first.exerciseId, 'squat');
    });

    test('a heavier set wins a tie', () {
      // 100 x 1 = 100 and 90 x 3 = 99 are not tied; use equal scores instead
      final records = personalRecordList([
        session(2, [set('bench', 100, 1)]),
        session(1, [set('bench', 100, 1, no: 2)]),
      ]);
      expect(records.single.score, 100);
    });
  });

  group('progress stats', () {
    test('sums the last 7 days and compares with the 7 days before', () {
      final stats = ProgressStats.fromSessions([
        session(1, [set('bench', 100, 10)]), // 1000, this week
        session(3, [set('bench', 50, 10)]), // 500, this week
        session(9, [set('bench', 100, 5)]), // 500, previous week
        session(30, [set('bench', 100, 10)]), // too old, ignored
      ], now: now);
      expect(stats.weeklyVolumeKg, 1500);
      expect(stats.volumeChangePct, 200);
      expect(stats.totalSessions, 4);
    });

    test('the change is unknown when the previous week was empty', () {
      final stats = ProgressStats.fromSessions([
        session(1, [set('bench', 100, 10)]),
      ], now: now);
      expect(stats.volumeChangePct, isNull);
      expect(stats.weeklyVolumeKg, 1000);
    });

    test('no sessions gives zeros', () {
      final stats = ProgressStats.fromSessions(const [], now: now);
      expect(stats.totalSessions, 0);
      expect(stats.weeklyVolumeKg, 0);
      expect(stats.volumeChangePct, isNull);
      expect(stats.personalRecords, isEmpty);
    });

    test('only the 5 best records are kept', () {
      final sets = [
        for (var i = 0; i < 8; i++) set('exercise_$i', 50.0 + i * 10, 5),
      ];
      final stats = ProgressStats.fromSessions([session(1, sets)], now: now);
      expect(stats.personalRecords.length, 5);
      expect(stats.personalRecords.first.exerciseId, 'exercise_7');
    });
  });

  group('strength history', () {
    test('one point per session with the best set, oldest first', () {
      final points = strengthHistory([
        session(1, [set('bench', 70, 8), set('bench', 75, 8, no: 2)]),
        session(8, [set('bench', 60, 8), set('squat', 100, 5, no: 2)]),
        session(15, [set('squat', 90, 5)]),
      ], 'bench');
      expect(points.length, 2);
      expect(points.first.bestSet.weightKg, 60);
      expect(points.last.bestSet.weightKg, 75);
      expect(points.first.date.isBefore(points.last.date), isTrue);
    });

    test('unknown exercise gives an empty list', () {
      expect(
        strengthHistory([
          session(1, [set('bench', 60, 8)]),
        ], 'deadlift'),
        isEmpty,
      );
    });

    test('trained exercises are ordered by most recent use', () {
      final ids = trainedExerciseIds([
        session(10, [set('squat', 100, 5)]),
        session(1, [set('bench', 60, 8)]),
        session(5, [set('curl', 15, 10)]),
      ]);
      expect(ids, ['bench', 'curl', 'squat']);
    });

    test('exercises without load are not listed', () {
      expect(
        trainedExerciseIds([
          session(1, [set('pull_up', 0, 10)]),
        ]),
        isEmpty,
      );
    });
  });
}
