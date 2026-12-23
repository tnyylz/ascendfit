import '../models/workout_log.dart';

abstract class WorkoutRepository {
  /// Starts a session and returns its id. [dayIndex] links it to a day of the
  /// active program. If an active session already exists and [reuseActive] is
  /// true, returns the existing active session id instead of creating a duplicate.
  Future<String> startSession({int? dayIndex, bool reuseActive = true});

  /// Logs a set and returns its generated id.
  Future<String> logSet(String sessionId, LoggedSet set);

  /// Updates an existing set's values and marks it pending for sync.
  Future<void> updateSet(String setId, LoggedSet updated);

  Future<void> deleteSet(String setId);

  Future<void> finishSession(String sessionId);

  /// Reopens a previously finished session so sets can still be edited.
  Future<void> reopenSession(String sessionId);

  /// Cancels a session: the session and its sets are soft-deleted.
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
