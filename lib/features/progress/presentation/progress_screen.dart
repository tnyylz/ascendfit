import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:ascendfit/features/progress/presentation/measurements_tab.dart';
import 'package:ascendfit/features/progress/presentation/strength_tab.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  int _selectedCategory = 0; // 0: Kilo, 1: Olculer, 2: Guc

  void _openAddMeasurementSheet(double lastWeight) {
    final controller = TextEditingController(
      text: lastWeight.toStringAsFixed(1),
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.sm,
            AppSpacing.screen,
            MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '\u00d6l\u00e7\u00fc ekle',
                style: context.textStyles.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'G\u00fcncel kilo (kg)',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: AppSpacing.buttonHeight,
                child: FilledButton(
                  onPressed: () async {
                    final parsed = double.tryParse(
                      controller.text.trim().replaceAll(',', '.'),
                    );
                    Navigator.of(sheetContext).pop();
                    if (parsed != null &&
                        parsed >= SafetyLimits.minWeightKg &&
                        parsed <= SafetyLimits.maxWeightKg) {
                      await ref
                          .read(measurementRepositoryProvider)
                          .add(
                            BodyMeasurement(
                              measuredAt: DateTime.now(),
                              weightKg: parsed,
                            ),
                          );
                      if (!mounted) return;
                      ref.invalidate(measurementsProvider);
                    }
                  },
                  child: const Text('Kaydet'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final profile = ref.watch(setupProvider).value?.profile;
    final measurements =
        ref.watch(measurementsProvider).value ?? const <BodyMeasurement>[];
    final stats = ref.watch(progressStatsProvider);

    final List<double> weightSeries = measurements.isNotEmpty
        ? [for (final m in measurements) m.weightKg]
        : [if (profile != null) profile.weightKg];
    final int spanDays = measurements.length >= 2
        ? measurements.last.measuredAt
              .difference(measurements.first.measuredAt)
              .inDays
        : 0;

    final double currentWeight = weightSeries.isNotEmpty
        ? weightSeries.last
        : (profile?.weightKg ?? 70.0);
    final double firstWeight = weightSeries.isNotEmpty
        ? weightSeries.first
        : currentWeight;
    final double delta = currentWeight - firstWeight;
    final String deltaPrefix = delta >= 0 ? '+' : '';

    final String volumeText =
        '${formatThousands(stats.weeklyVolumeKg.round())} kg';
    final String volumeDeltaText = stats.volumeChangePct == null
        ? '\u2014'
        : '${stats.volumeChangePct! >= 0 ? '+' : ''}%${stats.volumeChangePct} ge\u00e7en hafta';

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('\u0130lerleme', style: text.titleLarge),
                    Text(
                      AppStrings.measurementCount(weightSeries.length),
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Row(
                    children: List.generate(3, (index) {
                      const labels = [
                        'Kilo',
                        '\u00d6l\u00e7\u00fcler',
                        'G\u00fc\u00e7',
                      ];
                      final selected = index == _selectedCategory;
                      return Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          onTap: () =>
                              setState(() => _selectedCategory = index),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppSpacing.touch,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? colors.primaryContainer
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                AppRadius.input,
                              ),
                              border: selected
                                  ? Border.all(color: colors.primary)
                                  : null,
                            ),
                            child: Text(
                              labels[index],
                              style: text.labelLarge?.copyWith(
                                color: selected
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_selectedCategory == 1)
                  const MeasurementsTab()
                else if (_selectedCategory == 2)
                  const StrengthTab()
                else ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'G\u00fcncel kilo',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      formatOneDecimal(currentWeight),
                                      style: text.headlineMedium,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      'kg',
                                      style: text.bodyMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.full,
                                ),
                              ),
                              child: Text(
                                '$deltaPrefix${formatOneDecimal(delta)} kg',
                                style: text.labelSmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          height: 140,
                          child: CustomPaint(
                            painter: _WeightSeriesPainter(
                              values: weightSeries,
                              lineColor: colors.primary,
                              fillColor: colors.primaryContainer,
                              gridColor: colors.outlineVariant,
                              dotColor: colors.surface,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${AppStrings.firstLabel} (${formatOneDecimal(firstWeight)})',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              spanDays > 0 ? AppStrings.daysSpan(spanDays) : '',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '${AppStrings.lastLabel} (${formatOneDecimal(currentWeight)})',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Haftal\u0131k hacim',
                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(volumeText, style: text.titleLarge),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                volumeDeltaText,
                                style: text.labelSmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Toplam antrenman',
                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                '${stats.totalSessions} seans',
                                style: text.titleLarge,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Tamamlanan kay\u0131tlar',
                                style: text.labelSmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Ki\u015fisel rekorlar',
                              style: text.titleMedium,
                            ),
                            Icon(
                              Icons.emoji_events_outlined,
                              size: 20,
                              color: colors.secondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (stats.personalRecords.isEmpty)
                          Text(
                            'Hen\u00fcz kaydedilmi\u015f antrenman seti yok.',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          )
                        else
                          ...stats.personalRecords.map(
                            (item) => _PrRow(
                              exerciseDisplayName(item.exerciseId),
                              '${formatDecimal(item.bestSet.weightKg)} kg \u00d7 ${item.bestSet.reps}',
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    height: AppSpacing.buttonHeight,
                    child: FilledButton.icon(
                      onPressed: () => _openAddMeasurementSheet(currentWeight),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('\u00d6l\u00e7\u00fc ekle'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrRow extends StatelessWidget {
  const _PrRow(this.exercise, this.record);

  final String exercise;
  final String record;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(exercise, style: text.bodyLarge),
          Text(
            record,
            style: text.bodyLarge?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightSeriesPainter extends CustomPainter {
  const _WeightSeriesPainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
    required this.dotColor,
  });

  final List<double> values;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    canvas.drawLine(Offset(0, 24), Offset(size.width, 24), gridPaint);
    canvas.drawLine(Offset(0, 70), Offset(size.width, 70), gridPaint);
    canvas.drawLine(Offset(0, 116), Offset(size.width, 116), gridPaint);

    final minVal = values.reduce((a, b) => a < b ? a : b) - 0.5;
    final maxVal = values.reduce((a, b) => a > b ? a : b) + 0.5;
    final span = (maxVal - minVal).abs() < 0.01 ? 1.0 : (maxVal - minVal);

    const leftPad = 14.0;
    const rightPad = 14.0;
    const topPad = 24.0;
    const bottomPad = 116.0;
    final usableW = (size.width - leftPad - rightPad).clamp(1.0, size.width);
    final usableH = (bottomPad - topPad).clamp(1.0, size.height);

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final dx = values.length == 1
          ? leftPad + usableW / 2
          : leftPad + (usableW * i / (values.length - 1));
      final norm = ((values[i] - minVal) / span).clamp(0.0, 1.0);
      final dy = bottomPad - (norm * usableH);
      points.add(Offset(dx, dy));
    }

    final areaPath = Path()..moveTo(points.first.dx, bottomPad);
    for (final p in points) {
      areaPath.lineTo(p.dx, p.dy);
    }
    areaPath
      ..lineTo(points.last.dx, bottomPad)
      ..close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..color = fillColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.fill,
    );

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (int i = 0; i < points.length; i++) {
      final isLast = i == points.length - 1;
      canvas.drawCircle(
        points[i],
        isLast ? 5 : 3.5,
        Paint()
          ..color = isLast ? lineColor : dotColor
          ..style = PaintingStyle.fill,
      );
      if (!isLast) {
        canvas.drawCircle(
          points[i],
          3.5,
          Paint()
            ..color = lineColor
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeightSeriesPainter oldDelegate) => true;
}
