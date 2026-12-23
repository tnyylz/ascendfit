import '../models/body_measurement.dart';
import '../models/enums.dart';

enum WeightTrendStatus {
  insufficientData,
  onTrack,
  tooSlow,
  tooFast,
  oppositeDirection,
}

class WeightTrendEvaluation {
  const WeightTrendEvaluation({
    required this.status,
    required this.shouldSuggestRecalculation,
    required this.suggestedKcalDelta,
    this.previousWeekAvgKg,
    this.recentWeekAvgKg,
    this.weeklyChangeKg,
  });

  final WeightTrendStatus status;
  final double? previousWeekAvgKg;
  final double? recentWeekAvgKg;
  final double? weeklyChangeKg;
  final bool shouldSuggestRecalculation;
  final int suggestedKcalDelta;
}

/// Evaluates the 7-day average weight trend against [goal] without mutating
/// any saved target. Suggests recalculation when progress stalls, moves too
/// fast, or body weight shifts by >= 2 kg from [baselineWeightKg].
WeightTrendEvaluation evaluateWeightTrend({
  required Goal goal,
  required double baselineWeightKg,
  required List<BodyMeasurement> measurements,
  DateTime? now,
}) {
  final ref = now ?? DateTime.now();
  final recentStart = ref.subtract(const Duration(days: 7));
  final previousStart = ref.subtract(const Duration(days: 14));

  final recent = <double>[];
  final previous = <double>[];

  for (final m in measurements) {
    if (m.measuredAt.isAfter(ref)) continue;
    if (!m.measuredAt.isBefore(recentStart)) {
      recent.add(m.weightKg);
    } else if (!m.measuredAt.isBefore(previousStart)) {
      previous.add(m.weightKg);
    }
  }

  if (recent.length < 2 || previous.length < 2) {
    return const WeightTrendEvaluation(
      status: WeightTrendStatus.insufficientData,
      shouldSuggestRecalculation: false,
      suggestedKcalDelta: 0,
    );
  }

  final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
  final prevAvg = previous.reduce((a, b) => a + b) / previous.length;
  final delta = recentAvg - prevAvg;
  final shiftedFromBaseline = (recentAvg - baselineWeightKg).abs() >= 2.0;

  final (status, kcalDelta) = switch (goal) {
    Goal.loseFat => _evaluateFatLoss(delta),
    Goal.gainMuscle => _evaluateMuscleGain(delta),
    Goal.maintain => _evaluateMaintain(delta),
  };

  return WeightTrendEvaluation(
    status: status,
    previousWeekAvgKg: prevAvg,
    recentWeekAvgKg: recentAvg,
    weeklyChangeKg: delta,
    shouldSuggestRecalculation: kcalDelta != 0 || shiftedFromBaseline,
    suggestedKcalDelta: kcalDelta,
  );
}

(WeightTrendStatus, int) _evaluateFatLoss(double weeklyChangeKg) {
  if (weeklyChangeKg > 0.1) {
    return (WeightTrendStatus.oppositeDirection, -200);
  }
  if (weeklyChangeKg > -0.20) {
    return (WeightTrendStatus.tooSlow, -150);
  }
  if (weeklyChangeKg < -1.0) {
    return (WeightTrendStatus.tooFast, 150);
  }
  return (WeightTrendStatus.onTrack, 0);
}

(WeightTrendStatus, int) _evaluateMuscleGain(double weeklyChangeKg) {
  if (weeklyChangeKg < -0.10) {
    return (WeightTrendStatus.oppositeDirection, 200);
  }
  if (weeklyChangeKg < 0.10) {
    return (WeightTrendStatus.tooSlow, 150);
  }
  if (weeklyChangeKg > 0.50) {
    return (WeightTrendStatus.tooFast, -150);
  }
  return (WeightTrendStatus.onTrack, 0);
}

(WeightTrendStatus, int) _evaluateMaintain(double weeklyChangeKg) {
  if (weeklyChangeKg > 0.25) {
    return (WeightTrendStatus.tooFast, -150);
  }
  if (weeklyChangeKg < -0.25) {
    return (WeightTrendStatus.tooFast, 150);
  }
  return (WeightTrendStatus.onTrack, 0);
}
