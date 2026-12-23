import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/enum_parsing.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/models/workout_program.dart';
import '../../domain/repositories/program_repository.dart';
import '../local/app_database.dart';

class ProgramRepositoryImpl implements ProgramRepository {
  ProgramRepositoryImpl(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<void> saveActiveProgram(WorkoutProgram program, {String? name}) async {
    final now = _now();

    await _db.transaction(() async {
      await (_db.update(
        _db.programs,
      )..where((t) => t.isActive.equals(true) & t.deletedAt.isNull())).write(
        ProgramsCompanion(
          isActive: const Value(false),
          updatedAt: Value(now),
          syncState: const Value('pending'),
        ),
      );

      final programId = _uuid.v4();
      await _db
          .into(_db.programs)
          .insert(
            ProgramsCompanion.insert(
              id: programId,
              name: name ?? 'program',
              splitType: program.splitType,
              warnings: Value(program.warnings.map((w) => w.name).join(',')),
              createdAt: now,
              updatedAt: now,
            ),
          );

      for (final day in program.days) {
        final dayId = _uuid.v4();
        await _db
            .into(_db.programDays)
            .insert(
              ProgramDaysCompanion.insert(
                id: dayId,
                programId: programId,
                dayIndex: day.index,
                focus: day.focus,
                variant: day.variant,
                estimatedMinutes: day.estimatedMinutes,
                createdAt: now,
                updatedAt: now,
              ),
            );

        for (var i = 0; i < day.exercises.length; i++) {
          final e = day.exercises[i];
          await _db
              .into(_db.programExercises)
              .insert(
                ProgramExercisesCompanion.insert(
                  id: _uuid.v4(),
                  dayId: dayId,
                  exerciseId: e.exerciseId,
                  muscle: e.muscle,
                  isCompound: e.isCompound,
                  sets: e.sets,
                  repMin: e.repMin,
                  repMax: e.repMax,
                  restSeconds: e.restSeconds,
                  targetRir: Value(e.targetRir),
                  sortOrder: i,
                  createdAt: now,
                  updatedAt: now,
                ),
              );
        }
      }
    });
  }

  @override
  Future<WorkoutProgram?> getActiveProgram() async {
    final programRow =
        await (_db.select(_db.programs)
              ..where((t) => t.isActive.equals(true) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
              ..limit(1))
            .getSingleOrNull();
    if (programRow == null) return null;

    final dayRows =
        await (_db.select(_db.programDays)
              ..where(
                (t) => t.programId.equals(programRow.id) & t.deletedAt.isNull(),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.dayIndex)]))
            .get();

    final days = <ProgramDay>[];
    final weeklySets = <MuscleGroup, int>{};

    for (final d in dayRows) {
      final exRows =
          await (_db.select(_db.programExercises)
                ..where((t) => t.dayId.equals(d.id) & t.deletedAt.isNull())
                ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
              .get();

      final exercises = <ProgramExercise>[];
      for (final r in exRows) {
        exercises.add(
          ProgramExercise(
            exerciseId: r.exerciseId,
            muscle: r.muscle,
            isCompound: r.isCompound,
            sets: r.sets,
            repMin: r.repMin,
            repMax: r.repMax,
            restSeconds: r.restSeconds,
            targetRir: r.targetRir,
          ),
        );
        weeklySets[r.muscle] = (weeklySets[r.muscle] ?? 0) + r.sets;
      }

      days.add(
        ProgramDay(
          index: d.dayIndex,
          focus: d.focus,
          variant: d.variant,
          exercises: List.unmodifiable(exercises),
          estimatedMinutes: d.estimatedMinutes,
        ),
      );
    }

    final warnings = programRow.warnings
        .split(',')
        .where((s) => s.isNotEmpty)
        .map((s) => tryEnumByName(ProgramWarning.values, s)).whereType<ProgramWarning>()
        .toList();

    return WorkoutProgram(
      splitType: programRow.splitType,
      days: List.unmodifiable(days),
      weeklySets: Map.unmodifiable(weeklySets),
      warnings: List.unmodifiable(warnings),
    );
  }
}
