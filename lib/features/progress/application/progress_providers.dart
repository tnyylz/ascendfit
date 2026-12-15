import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// All saved body measurements, oldest first.
/// After saving a new one, call ref.invalidate(measurementsProvider).
final measurementsProvider = FutureProvider<List<BodyMeasurement>>((ref) {
  return ref.watch(measurementRepositoryProvider).getAll();
});
