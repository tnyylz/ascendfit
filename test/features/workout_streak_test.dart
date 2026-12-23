import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 24, 15);

  WorkoutSession finished(int daysAgo) {
    final dt = now.subtract(Duration(days: daysAgo));
    return WorkoutSession(
      id: 's_$daysAgo',
      startedAt: dt,
      endedAt: dt.add(const Duration(minutes: 45)),
    );
  }

  test('returns 0 when there are no finished sessions', () {
    expect(calculateWorkoutStreak(const [], now: now), 0);
    expect(
      calculateWorkoutStreak(
        [WorkoutSession(id: 'open', startedAt: now)],
        now: now,
      ),
      0,
    );
  });

  test('counts consecutive days ending today or yesterday', () {
    expect(
      calculateWorkoutStreak(
        [finished(0), finished(1), finished(2), finished(4)],
        now: now,
      ),
      3,
    );
    expect(
      calculateWorkoutStreak(
        [finished(1), finished(2)],
        now: now,
      ),
      2,
    );
  });

  test('returns 0 when last finished session was 2+ days ago', () {
    expect(calculateWorkoutStreak([finished(2), finished(3)], now: now), 0);
  });
}
