/// One performed set.
class LoggedSet {
  const LoggedSet({
    this.id,
    required this.exerciseId,
    required this.setNo,
    required this.weightKg,
    required this.reps,
    this.rir,
    required this.completedAt,
  });

  /// Null until the set has been saved.
  final String? id;
  final String exerciseId;

  /// 1-based position of the set within its exercise.
  final int setNo;
  final double weightKg;
  final int reps;

  /// Reps in reserve (optional).
  final int? rir;
  final DateTime completedAt;
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.dayIndex,
    this.sets = const [],
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// Index of the program day this session followed (null for a free workout).
  final int? dayIndex;
  final List<LoggedSet> sets;

  bool get isFinished => endedAt != null;

  Duration? get duration => endedAt?.difference(startedAt);

  /// Sum of weight x reps over all sets.
  double get volumeKg =>
      sets.fold<double>(0, (sum, s) => sum + s.weightKg * s.reps);
}
