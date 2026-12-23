import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/nutrition/weight_trend_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 24, 12);

  BodyMeasurement entry(int daysAgo, double kg) => BodyMeasurement(
    measuredAt: now.subtract(Duration(days: daysAgo)),
    weightKg: kg,
  );

  test('returns insufficientData when fewer than 2 entries per week', () {
    final result = evaluateWeightTrend(
      goal: Goal.loseFat,
      baselineWeightKg: 80,
      measurements: [entry(1, 79.5), entry(10, 80.0)],
      now: now,
    );
    expect(result.status, WeightTrendStatus.insufficientData);
    expect(result.shouldSuggestRecalculation, isFalse);
    expect(result.suggestedKcalDelta, 0);
  });

  test('detects onTrack fat loss and recalculates when >= 2 kg shifted', () {
    final result = evaluateWeightTrend(
      goal: Goal.loseFat,
      baselineWeightKg: 82.0,
      measurements: [
        entry(12, 80.5),
        entry(9, 80.3),
        entry(4, 79.9),
        entry(1, 79.7),
      ],
      now: now,
    );
    expect(result.status, WeightTrendStatus.onTrack);
    expect(result.suggestedKcalDelta, 0);
    expect(result.shouldSuggestRecalculation, isTrue);
  });

  test('detects stalled fat loss and suggests kcal reduction', () {
    final result = evaluateWeightTrend(
      goal: Goal.loseFat,
      baselineWeightKg: 80,
      measurements: [
        entry(12, 80.0),
        entry(9, 80.0),
        entry(4, 79.95),
        entry(1, 79.95),
      ],
      now: now,
    );
    expect(result.status, WeightTrendStatus.tooSlow);
    expect(result.suggestedKcalDelta, -150);
    expect(result.shouldSuggestRecalculation, isTrue);
  });

  test('detects opposite direction during muscle gain', () {
    final result = evaluateWeightTrend(
      goal: Goal.gainMuscle,
      baselineWeightKg: 75,
      measurements: [
        entry(12, 75.2),
        entry(9, 75.0),
        entry(4, 74.7),
        entry(1, 74.5),
      ],
      now: now,
    );
    expect(result.status, WeightTrendStatus.oppositeDirection);
    expect(result.suggestedKcalDelta, 200);
    expect(result.shouldSuggestRecalculation, isTrue);
  });
}
