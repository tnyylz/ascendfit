import 'package:ascendfit/domain/models/workout_log.dart';

/// Estimated one repetition maximum (Epley formula). Reps above 12 count as 12
/// because the estimate gets unreliable for high reps.
double estimatedOneRepMax(double weightKg, int reps) {
  if (weightKg <= 0 || reps <= 0) return 0;
  if (reps == 1) return weightKg;
  final counted = reps > 12 ? 12 : reps;
  return weightKg * (1 + counted / 30);
}

class PersonalRecordItem {
  const PersonalRecordItem({
    required this.exerciseId,
    required this.bestSet,
    required this.score,
  });

  final String exerciseId;
  final LoggedSet bestSet;

  /// Estimated one rep max of [bestSet], in kg.
  final double score;
}

/// Best set of every exercise ranked by estimated 1RM (highest first).
/// Sets without weight (pure bodyweight work) cannot be ranked and are skipped.
List<PersonalRecordItem> personalRecordList(List<WorkoutSession> sessions) {
  final best = <String, PersonalRecordItem>{};
  for (final session in sessions) {
    for (final set in session.sets) {
      final score = estimatedOneRepMax(set.weightKg, set.reps);
      if (score <= 0) continue;
      final existing = best[set.exerciseId];
      if (existing == null ||
          score > existing.score ||
          (score == existing.score &&
              set.weightKg > existing.bestSet.weightKg)) {
        best[set.exerciseId] = PersonalRecordItem(
          exerciseId: set.exerciseId,
          bestSet: set,
          score: score,
        );
      }
    }
  }
  return best.values.toList()..sort((a, b) => b.score.compareTo(a.score));
}

class ProgressStats {
  const ProgressStats({
    required this.totalSessions,
    required this.weeklyVolumeKg,
    required this.volumeChangePct,
    required this.personalRecords,
  });

  final int totalSessions;
  final double weeklyVolumeKg;

  /// Null when the previous 7 days had no workout.
  final int? volumeChangePct;

  /// The 5 best records.
  final List<PersonalRecordItem> personalRecords;

  factory ProgressStats.fromSessions(
    List<WorkoutSession> sessions, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final currentStart = reference.subtract(const Duration(days: 7));
    final previousStart = reference.subtract(const Duration(days: 14));

    var current = 0.0;
    var previous = 0.0;
    for (final session in sessions) {
      final anchor = session.endedAt ?? session.startedAt;
      if (anchor.isAfter(currentStart)) {
        current += session.volumeKg;
      } else if (anchor.isAfter(previousStart)) {
        previous += session.volumeKg;
      }
    }

    int? changePct;
    if (previous > 0) {
      changePct = (((current - previous) / previous) * 100).round();
    }

    return ProgressStats(
      totalSessions: sessions.length,
      weeklyVolumeKg: current,
      volumeChangePct: changePct,
      personalRecords: personalRecordList(sessions).take(5).toList(),
    );
  }
}

class StrengthPoint {
  const StrengthPoint({
    required this.date,
    required this.bestSet,
    required this.estimatedOneRepMax,
  });

  final DateTime date;
  final LoggedSet bestSet;
  final double estimatedOneRepMax;
}

/// The best set of [exerciseId] in every session, oldest first.
List<StrengthPoint> strengthHistory(
  List<WorkoutSession> sessions,
  String exerciseId,
) {
  final points = <StrengthPoint>[];
  for (final session in sessions) {
    LoggedSet? best;
    var bestScore = 0.0;
    for (final s in session.sets) {
      if (s.exerciseId != exerciseId) continue;
      final score = estimatedOneRepMax(s.weightKg, s.reps);
      if (score > bestScore) {
        best = s;
        bestScore = score;
      }
    }
    if (best != null) {
      points.add(
        StrengthPoint(
          date: session.endedAt ?? session.startedAt,
          bestSet: best,
          estimatedOneRepMax: bestScore,
        ),
      );
    }
  }
  points.sort((a, b) => a.date.compareTo(b.date));
  return points;
}

/// Exercise ids that have at least one weighted set, most recently trained first.
List<String> trainedExerciseIds(List<WorkoutSession> sessions) {
  final ordered = [...sessions]
    ..sort(
      (a, b) => (b.endedAt ?? b.startedAt).compareTo(a.endedAt ?? a.startedAt),
    );
  final seen = <String>{};
  for (final session in ordered) {
    for (final s in session.sets) {
      if (estimatedOneRepMax(s.weightKg, s.reps) > 0) seen.add(s.exerciseId);
    }
  }
  return seen.toList();
}
