import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/workout_log.dart';
import '../../domain/repositories/workout_repository.dart';
import '../local/app_database.dart';

class WorkoutRepositoryImpl implements WorkoutRepository {
  WorkoutRepositoryImpl(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<String> startSession({int? dayIndex}) async {
    final now = _now();

    String? dayId;
    if (dayIndex != null) {
      final program =
          await (_db.select(_db.programs)
                ..where((t) => t.isActive.equals(true) & t.deletedAt.isNull())
                ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
                ..limit(1))
              .getSingleOrNull();
      if (program != null) {
        final day =
            await (_db.select(_db.programDays)..where(
                  (t) =>
                      t.programId.equals(program.id) &
                      t.dayIndex.equals(dayIndex) &
                      t.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        dayId = day?.id;
      }
    }

    final id = _uuid.v4();
    await _db
        .into(_db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            programDayId: Value(dayId),
            startedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  @override
  Future<void> logSet(String sessionId, LoggedSet set) async {
    final now = _now();
    await _db
        .into(_db.workoutSets)
        .insert(
          WorkoutSetsCompanion.insert(
            id: _uuid.v4(),
            sessionId: sessionId,
            exerciseId: set.exerciseId,
            setNo: set.setNo,
            weightKg: set.weightKg,
            reps: set.reps,
            rir: Value(set.rir),
            completedAt: set.completedAt,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  @override
  Future<void> deleteSet(String setId) async {
    final now = _now();
    await (_db.update(_db.workoutSets)..where((t) => t.id.equals(setId))).write(
      WorkoutSetsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value('pending'),
      ),
    );
  }

  @override
  Future<void> finishSession(String sessionId) async {
    final now = _now();
    await (_db.update(
      _db.workoutSessions,
    )..where((t) => t.id.equals(sessionId))).write(
      WorkoutSessionsCompanion(
        endedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value('pending'),
      ),
    );
  }

  @override
  Future<void> discardSession(String sessionId) async {
    final now = _now();
    await _db.transaction(() async {
      await (_db.update(
        _db.workoutSets,
      )..where((t) => t.sessionId.equals(sessionId))).write(
        WorkoutSetsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value('pending'),
        ),
      );
      await (_db.update(
        _db.workoutSessions,
      )..where((t) => t.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value('pending'),
        ),
      );
    });
  }

  @override
  Future<WorkoutSession?> getSession(String sessionId) async {
    final row =
        await (_db.select(_db.workoutSessions)
              ..where((t) => t.id.equals(sessionId) & t.deletedAt.isNull()))
            .getSingleOrNull();
    return row == null ? null : _toSession(row);
  }

  @override
  Future<WorkoutSession?> getActiveSession() async {
    final row =
        await (_db.select(_db.workoutSessions)
              ..where((t) => t.endedAt.isNull() & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _toSession(row);
  }

  @override
  Future<List<WorkoutSession>> getRecentSessions({int limit = 20}) async {
    final rows =
        await (_db.select(_db.workoutSessions)
              ..where((t) => t.endedAt.isNotNull() & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
              ..limit(limit))
            .get();
    return [for (final r in rows) await _toSession(r)];
  }

  @override
  Future<List<LoggedSet>> getLastPerformance(String exerciseId) async {
    final sessions =
        await (_db.select(_db.workoutSessions)
              ..where((t) => t.endedAt.isNotNull() & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
              ..limit(30))
            .get();

    for (final session in sessions) {
      final rows =
          await (_db.select(_db.workoutSets)
                ..where(
                  (t) =>
                      t.sessionId.equals(session.id) &
                      t.exerciseId.equals(exerciseId) &
                      t.deletedAt.isNull(),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.setNo)]))
              .get();
      if (rows.isNotEmpty) return [for (final r in rows) _toSet(r)];
    }
    return const [];
  }

  LoggedSet _toSet(WorkoutSetRow r) => LoggedSet(
    id: r.id,
    exerciseId: r.exerciseId,
    setNo: r.setNo,
    weightKg: r.weightKg,
    reps: r.reps,
    rir: r.rir,
    completedAt: r.completedAt,
  );

  Future<WorkoutSession> _toSession(WorkoutSessionRow row) async {
    final setRows =
        await (_db.select(_db.workoutSets)
              ..where((t) => t.sessionId.equals(row.id) & t.deletedAt.isNull())
              ..orderBy([
                (t) => OrderingTerm.asc(t.completedAt),
                (t) => OrderingTerm.asc(t.setNo),
              ]))
            .get();

    int? dayIndex;
    final dayId = row.programDayId;
    if (dayId != null) {
      final day = await (_db.select(
        _db.programDays,
      )..where((t) => t.id.equals(dayId))).getSingleOrNull();
      dayIndex = day?.dayIndex;
    }

    return WorkoutSession(
      id: row.id,
      startedAt: row.startedAt,
      endedAt: row.endedAt,
      dayIndex: dayIndex,
      sets: [for (final r in setRows) _toSet(r)],
    );
  }
}
