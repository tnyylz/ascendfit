import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/body_measurement.dart';
import '../../domain/repositories/measurement_repository.dart';
import '../local/app_database.dart';

class MeasurementRepositoryImpl implements MeasurementRepository {
  MeasurementRepositoryImpl(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;
  static const _uuid = Uuid();

  @override
  Future<List<BodyMeasurement>> getAll() async {
    final rows =
        await (_db.select(_db.bodyMeasurements)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([
                (t) => OrderingTerm.asc(t.measuredAt),
                (t) => OrderingTerm.asc(t.createdAt),
              ]))
            .get();
    return [
      for (final r in rows)
        BodyMeasurement(
          id: r.id,
          measuredAt: r.measuredAt,
          weightKg: r.weightKg,
          bodyFatPct: r.bodyFatPct,
          waistCm: r.waistCm,
          chestCm: r.chestCm,
          armCm: r.armCm,
          thighCm: r.thighCm,
        ),
    ];
  }

  @override
  Future<void> add(BodyMeasurement m) async {
    final now = _now();
    await _db
        .into(_db.bodyMeasurements)
        .insert(
          BodyMeasurementsCompanion.insert(
            id: _uuid.v4(),
            measuredAt: m.measuredAt,
            weightKg: m.weightKg,
            bodyFatPct: Value(m.bodyFatPct),
            waistCm: Value(m.waistCm),
            chestCm: Value(m.chestCm),
            armCm: Value(m.armCm),
            thighCm: Value(m.thighCm),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }
}
