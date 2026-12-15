import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/repositories/measurement_repository_impl.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late MeasurementRepositoryImpl repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = MeasurementRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('starts empty', () async {
    expect(await repo.getAll(), isEmpty);
  });

  test('saves a measurement and reads it back', () async {
    await repo.add(
      BodyMeasurement(
        measuredAt: DateTime(2026, 12, 14),
        weightKg: 76.5,
        waistCm: 82,
      ),
    );

    final all = await repo.getAll();
    expect(all.length, 1);
    expect(all.first.id, isNotNull);
    expect(all.first.weightKg, 76.5);
    expect(all.first.waistCm, 82);
    expect(all.first.chestCm, isNull);
  });

  test(
    'returns measurements oldest first, whatever the insert order',
    () async {
      await repo.add(
        BodyMeasurement(measuredAt: DateTime(2026, 12, 20), weightKg: 77),
      );
      await repo.add(
        BodyMeasurement(measuredAt: DateTime(2026, 12, 1), weightKg: 75),
      );
      await repo.add(
        BodyMeasurement(measuredAt: DateTime(2026, 12, 10), weightKg: 76),
      );

      final weights = (await repo.getAll()).map((m) => m.weightKg).toList();
      expect(weights, [75, 76, 77]);
    },
  );
}
