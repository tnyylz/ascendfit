/// One body measurement entry (weight is required, the rest is optional).
class BodyMeasurement {
  const BodyMeasurement({
    this.id,
    required this.measuredAt,
    required this.weightKg,
    this.bodyFatPct,
    this.waistCm,
    this.chestCm,
    this.armCm,
    this.thighCm,
  });

  /// Null until the measurement has been saved.
  final String? id;
  final DateTime measuredAt;
  final double weightKg;
  final double? bodyFatPct;
  final double? waistCm;
  final double? chestCm;
  final double? armCm;
  final double? thighCm;
}
