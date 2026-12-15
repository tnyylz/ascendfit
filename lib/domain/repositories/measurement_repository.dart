import '../models/body_measurement.dart';

abstract class MeasurementRepository {
  /// All measurements, oldest first.
  Future<List<BodyMeasurement>> getAll();

  Future<void> add(BodyMeasurement measurement);
}
