import 'dart:math' as math;

import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/app_typography.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:ascendfit/core/widgets/pills.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:ascendfit/features/workout/presentation/exercise_detail_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String _shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';

String _setText(double kg, int reps) =>
    AppStrings.setText(formatDecimal(kg), reps);

/// Content of the "Strength" category of the progress screen.
class StrengthTab extends ConsumerStatefulWidget {
  const StrengthTab({super.key});

  @override
  ConsumerState<StrengthTab> createState() => _StrengthTabState();
}

class _StrengthTabState extends ConsumerState<StrengthTab> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final trained = ref.watch(trainedExercisesProvider);

    if (trained.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Text(
          AppStrings.noStrengthData,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      );
    }

    final selected = (_selected != null && trained.contains(_selected))
        ? _selected!
        : trained.first;
    final points = ref.watch(strengthHistoryProvider(selected));
    final records = ref.watch(personalRecordsProvider);

    final bestPoint = points.isEmpty
        ? null
        : points.reduce(
            (a, b) => a.estimatedOneRepMax >= b.estimatedOneRepMax ? a : b,
          );
    final lastPoint = points.isEmpty ? null : points.last;
    final change = points.length >= 2
        ? points.last.estimatedOneRepMax - points.first.estimatedOneRepMax
        : null;

    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: text.labelLarge?.tabular),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final id in trained.take(8))
              FilterPill(
                label: exerciseDisplayName(id),
                selected: id == selected,
                onTap: () => setState(() => _selected = id),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.strengthTitle, style: text.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppStrings.oneRmNote,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
              if (points.length < 2)
                Text(
                  AppStrings.needTwoWorkouts,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else ...[
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _LinePainter(
                      values: [for (final p in points) p.estimatedOneRepMax],
                      line: scheme.primary,
                      fill: scheme.primaryContainer,
                      grid: scheme.outlineVariant,
                      dot: scheme.surface,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _shortDate(points.first.date),
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      _shortDate(points.last.date),
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
              if (bestPoint != null && lastPoint != null) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    stat(
                      AppStrings.recordLabel,
                      '${formatOneDecimal(bestPoint.estimatedOneRepMax)} ${AppStrings.unitKg}',
                    ),
                    stat(
                      AppStrings.lastWorkoutLabel,
                      _setText(
                        lastPoint.bestSet.weightKg,
                        lastPoint.bestSet.reps,
                      ),
                    ),
                    stat(
                      AppStrings.changeLabel,
                      change == null
                          ? '\u2014'
                          : '${change > 0 ? '+' : (change < 0 ? '\u2212' : '')}${formatOneDecimal(change.abs())} ${AppStrings.unitKg}',
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.allRecords, style: text.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < records.length; i++) ...[
                if (i > 0) const Divider(),
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ExerciseDetailScreen(
                        exerciseId: records[i].exerciseId,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            exerciseDisplayName(records[i].exerciseId),
                            style: text.bodyMedium,
                          ),
                        ),
                        Text(
                          _setText(
                            records[i].bestSet.weightKg,
                            records[i].bestSet.reps,
                          ),
                          style: text.labelLarge?.tabular,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.line,
    required this.fill,
    required this.grid,
    required this.dot,
  });

  final List<double> values;
  final Color line;
  final Color fill;
  final Color grid;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    const pad = 8.0;
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;

    Offset point(int i) => Offset(
      pad + w * i / (values.length - 1),
      pad + h * (1 - (values[i] - minV) / range),
    );

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 2; k++) {
      final y = pad + h * k / 2;
      canvas.drawLine(Offset(pad, y), Offset(pad + w, y), gridPaint);
    }

    final linePath = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      linePath.lineTo(point(i).dx, point(i).dy);
    }
    final fillPath = Path.from(linePath)
      ..lineTo(point(values.length - 1).dx, pad + h)
      ..lineTo(point(0).dx, pad + h)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = fill);
    canvas.drawPath(
      linePath,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < values.length; i++) {
      final isLast = i == values.length - 1;
      canvas.drawCircle(
        point(i),
        isLast ? 5 : 3.5,
        Paint()..color = isLast ? line : dot,
      );
      if (!isLast) {
        canvas.drawCircle(
          point(i),
          3.5,
          Paint()
            ..color = line
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.line != line ||
      oldDelegate.fill != fill ||
      oldDelegate.grid != grid ||
      oldDelegate.dot != dot;
}
