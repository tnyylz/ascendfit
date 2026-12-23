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
  Future<String> startSession({
    int? dayIndex,
    bool reuseActive = true,
  }) async {
    if (reuseActive) {
      final active = await getActiveSession();
      if (active != null) return active.id;
    }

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
  Future<String> logSet(String sessionId, LoggedSet set) async {
    final now = _now();
    final id = _uuid.v4();
    await _db
        .into(_db.workoutSets)
        .insert(
          WorkoutSetsCompanion.insert(
            id: id,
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
    return id;
  }

  @override
  Future<void> updateSet(String setId, LoggedSet updated) async {
    final now = _now();
    await (_db.update(_db.workoutSets)..where((t) => t.id.equals(setId))).write(
      WorkoutSetsCompanion(
        setNo: Value(updated.setNo),
        weightKg: Value(updated.weightKg),
        reps: Value(updated.reps),
        rir: Value(updated.rir),
        completedAt: Value(updated.completedAt),
        updatedAt: Value(now),
        syncState: const Value('pending'),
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
  Future<void> reopenSession(String sessionId) async {
    final now = _now();
    await (_db.update(
      _db.workoutSessions,
    )..where((t) => t.id.equals(sessionId))).write(
      WorkoutSessionsCompanion(
        endedAt: const Value(null),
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
    if (rows.isEmpty) return const [];

    final sessionIds = [for (final r in rows) r.id];
    final allSets =
        await (_db.select(_db.workoutSets)
              ..where(
                (t) => t.sessionId.isIn(sessionIds) & t.deletedAt.isNull(),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.completedAt),
                (t) => OrderingTerm.asc(t.setNo),
              ]))
            .get();

    final setsBySession = <String, List<LoggedSet>>{};
    for (final s in allSets) {
      (setsBySession[s.sessionId] ??= []).add(_toSet(s));
    }

    final dayIds = {
      for (final r in rows)
        if (r.programDayId != null) r.programDayId!,
    }.toList();

    final dayIndexById = <String, int>{};
    if (dayIds.isNotEmpty) {
      final days = await (_db.select(
        _db.programDays,
      )..where((t) => t.id.isIn(dayIds))).get();
      for (final d in days) {
        dayIndexById[d.id] = d.dayIndex;
      }
    }

    return [
      for (final r in rows)
        WorkoutSession(
          id: r.id,
          startedAt: r.startedAt,
          endedAt: r.endedAt,
          dayIndex: r.programDayId != null ? dayIndexById[r.programDayId!] : null,
          sets: setsBySession[r.id] ?? const [],
        ),
    ];
  }

  @override
  Future<List<LoggedSet>> getLastPerformance(String exerciseId) async {
    final sets = _db.workoutSets;
    final sessions = _db.workoutSessions;

    final query =
        _db.select(sets).join([
            innerJoin(sessions, sessions.id.equalsExp(sets.sessionId)),
          ])
          ..where(
            sets.exerciseId.equals(exerciseId) &
                sets.deletedAt.isNull() &
                sessions.deletedAt.isNull() &
                sessions.endedAt.isNotNull(),
          )
          ..orderBy([
            OrderingTerm.desc(sessions.endedAt),
            OrderingTerm.asc(sets.setNo),
          ]);

    final rows = await query.get();
    if (rows.isEmpty) return const [];

    final latestSessionId = rows.first.readTable(sessions).id;
    return [
      for (final row in rows)
        if (row.readTable(sessions).id == latestSessionId)
          _toSet(row.readTable(sets)),
    ];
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
