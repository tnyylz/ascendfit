import 'dart:convert';

import 'package:drift/drift.dart';

import '../local/app_database.dart';

enum BackupRestoreMode { replace, merge }

class BackupFormatException implements FormatException {
  const BackupFormatException(this.message);

  @override
  final String message;

  @override
  int? get offset => null;

  @override
  Object? get source => null;

  @override
  String toString() => 'BackupFormatException: $message';
}

class BackupSummary {
  const BackupSummary({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tableCounts,
  });

  final int schemaVersion;
  final DateTime? exportedAt;
  final Map<String, int> tableCounts;

  int get totalRecords => tableCounts.values.fold(0, (a, b) => a + b);
}

class LocalBackupService {
  LocalBackupService(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  static const int currentSchemaVersion = 1;

  static const List<String> _tableKeys = [
    'profiles',
    'bodyMeasurements',
    'nutritionTargets',
    'programs',
    'programDays',
    'programExercises',
    'workoutSessions',
    'workoutSets',
    'foodLogEntries',
    'customFoods',
  ];

  Future<Map<String, dynamic>> exportMap() async {
    final profiles = await (_db.select(
      _db.profiles,
    )..where((t) => t.deletedAt.isNull())).get();
    final measurements = await (_db.select(
      _db.bodyMeasurements,
    )..where((t) => t.deletedAt.isNull())).get();
    final targets = await (_db.select(
      _db.nutritionTargets,
    )..where((t) => t.deletedAt.isNull())).get();
    final programs = await (_db.select(
      _db.programs,
    )..where((t) => t.deletedAt.isNull())).get();
    final programDays = await (_db.select(
      _db.programDays,
    )..where((t) => t.deletedAt.isNull())).get();
    final programExercises = await (_db.select(
      _db.programExercises,
    )..where((t) => t.deletedAt.isNull())).get();
    final sessions = await (_db.select(
      _db.workoutSessions,
    )..where((t) => t.deletedAt.isNull())).get();
    final sets = await (_db.select(
      _db.workoutSets,
    )..where((t) => t.deletedAt.isNull())).get();
    final foodLogs = await (_db.select(
      _db.foodLogEntries,
    )..where((t) => t.deletedAt.isNull())).get();
    final customFoods = await (_db.select(
      _db.customFoods,
    )..where((t) => t.deletedAt.isNull())).get();

    return {
      'schemaVersion': currentSchemaVersion,
      'exportedAt': _now().toUtc().toIso8601String(),
      'tables': {
        'profiles': [for (final r in profiles) r.toJson()],
        'bodyMeasurements': [for (final r in measurements) r.toJson()],
        'nutritionTargets': [for (final r in targets) r.toJson()],
        'programs': [for (final r in programs) r.toJson()],
        'programDays': [for (final r in programDays) r.toJson()],
        'programExercises': [for (final r in programExercises) r.toJson()],
        'workoutSessions': [for (final r in sessions) r.toJson()],
        'workoutSets': [for (final r in sets) r.toJson()],
        'foodLogEntries': [for (final r in foodLogs) r.toJson()],
        'customFoods': [for (final r in customFoods) r.toJson()],
      },
    };
  }

  Future<String> exportJson() async {
    return jsonEncode(await exportMap());
  }

  BackupSummary inspectJson(String rawJson) {
    final payload = _decodeAndValidate(rawJson);
    final tables = payload['tables'] as Map<String, dynamic>;
    final counts = <String, int>{
      for (final key in _tableKeys)
        key: (tables[key] as List<dynamic>? ?? const []).length,
    };
    final exportedRaw = payload['exportedAt'] as String?;
    return BackupSummary(
      schemaVersion: payload['schemaVersion'] as int,
      exportedAt: exportedRaw == null ? null : DateTime.tryParse(exportedRaw),
      tableCounts: counts,
    );
  }

  Future<BackupSummary> restoreJson(
    String rawJson, {
    BackupRestoreMode mode = BackupRestoreMode.merge,
  }) async {
    final payload = _decodeAndValidate(rawJson);
    final tables = payload['tables'] as Map<String, dynamic>;
    final summary = inspectJson(rawJson);

    final profiles = _parseRows(tables['profiles'], ProfileRow.fromJson);
    final measurements = _parseRows(
      tables['bodyMeasurements'],
      BodyMeasurementRow.fromJson,
    );
    final targets = _parseRows(
      tables['nutritionTargets'],
      NutritionTargetRow.fromJson,
    );
    final programs = _parseRows(tables['programs'], ProgramRow.fromJson);
    final programDays = _parseRows(
      tables['programDays'],
      ProgramDayRow.fromJson,
    );
    final programExercises = _parseRows(
      tables['programExercises'],
      ProgramExerciseRow.fromJson,
    );
    final sessions = _parseRows(
      tables['workoutSessions'],
      WorkoutSessionRow.fromJson,
    );
    final sets = _parseRows(tables['workoutSets'], WorkoutSetRow.fromJson);
    final foodLogs = _parseRows(tables['foodLogEntries'], FoodLogRow.fromJson);
    final customFoods = _parseRows(
      tables['customFoods'],
      CustomFoodRow.fromJson,
    );

    final insertMode = mode == BackupRestoreMode.replace
        ? InsertMode.insertOrReplace
        : InsertMode.insertOrIgnore;

    await _db.transaction(() async {
      if (mode == BackupRestoreMode.replace) {
        // Delete child tables before parent tables to satisfy foreign keys.
        await _db.delete(_db.workoutSets).go();
        await _db.delete(_db.workoutSessions).go();
        await _db.delete(_db.programExercises).go();
        await _db.delete(_db.programDays).go();
        await _db.delete(_db.programs).go();
        await _db.delete(_db.foodLogEntries).go();
        await _db.delete(_db.customFoods).go();
        await _db.delete(_db.nutritionTargets).go();
        await _db.delete(_db.bodyMeasurements).go();
        await _db.delete(_db.profiles).go();
      }

      await _insertAll(_db.profiles, profiles, insertMode);
      await _insertAll(_db.bodyMeasurements, measurements, insertMode);
      await _insertAll(_db.nutritionTargets, targets, insertMode);
      await _insertAll(_db.programs, programs, insertMode);
      await _insertAll(_db.programDays, programDays, insertMode);
      await _insertAll(_db.programExercises, programExercises, insertMode);
      await _insertAll(_db.workoutSessions, sessions, insertMode);
      await _insertAll(_db.workoutSets, sets, insertMode);
      await _insertAll(_db.foodLogEntries, foodLogs, insertMode);
      await _insertAll(_db.customFoods, customFoods, insertMode);
    });

    return summary;
  }

  Future<void> _insertAll<T extends Table, D extends Insertable<D>>(
    TableInfo<T, D> table,
    List<D> rows,
    InsertMode mode,
  ) async {
    for (final row in rows) {
      await _db.into(table).insert(row, mode: mode);
    }
  }

  Map<String, dynamic> _decodeAndValidate(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw BackupFormatException('Invalid JSON: ${e.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException('Backup root must be a JSON object.');
    }

    final version = decoded['schemaVersion'];
    if (version is! int) {
      throw const BackupFormatException('Missing or invalid schemaVersion.');
    }
    if (version != currentSchemaVersion) {
      throw BackupFormatException(
        'Unsupported backup schemaVersion: $version.',
      );
    }

    final tables = decoded['tables'];
    if (tables is! Map<String, dynamic>) {
      throw const BackupFormatException('Missing or invalid tables map.');
    }
    return decoded;
  }

  List<T> _parseRows<T>(
    Object? rawList,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (rawList == null) return const [];
    if (rawList is! List<dynamic>) {
      throw const BackupFormatException('Table payload must be a JSON array.');
    }
    final rows = <T>[];
    for (final item in rawList) {
      if (item is! Map<String, dynamic>) {
        throw const BackupFormatException('Table row must be a JSON object.');
      }
      try {
        rows.add(fromJson(item));
      } catch (e) {
        throw BackupFormatException('Malformed row payload: $e');
      }
    }
    return rows;
  }
}
