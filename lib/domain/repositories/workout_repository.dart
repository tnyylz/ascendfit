import '../models/workout_log.dart';

abstract class WorkoutRepository {
  /// Starts a session and returns its id. [dayIndex] links it to a day of the
  /// active program.
  Future<String> startSession({int? dayIndex});

  Future<void> logSet(String sessionId, LoggedSet set);

  Future<void> deleteSet(String setId);

  Future<void> finishSession(String sessionId);

  /// Cancels a session: the session and its sets are hidden.
  Future<void> discardSession(String sessionId);

  Future<WorkoutSession?> getSession(String sessionId);

  /// The latest started but not finished session, or null.
  Future<WorkoutSession?> getActiveSession();

  /// Finished sessions, newest first.
  Future<List<WorkoutSession>> getRecentSessions({int limit = 20});

  /// The sets of [exerciseId] from its most recent finished session
  /// (ordered by set number), or an empty list.
  Future<List<LoggedSet>> getLastPerformance(String exerciseId);
}
