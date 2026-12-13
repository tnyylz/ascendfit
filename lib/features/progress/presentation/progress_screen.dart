import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/app_bottom_nav.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({
    super.key,
    this.currentTabIndex = 3,
    this.onTabSelected,
  });

  final int currentTabIndex;
  final ValueChanged<int>? onTabSelected;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  int _selectedCategory = 0; // 0: Kilo, 1: Ölçüler, 2: Güç
  final List<double> _weightSeries = [74.2, 74.5, 74.8, 75.0, 75.3, 75.5, 75.8, 76.0];

  String _formatTr(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  void _openAddMeasurementSheet() {
    final controller = TextEditingController(
      text: _weightSeries.last.toStringAsFixed(1),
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
              Text('Ölçü ekle', style: context.textStyles.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Güncel kilo (kg)'),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: AppSpacing.buttonHeight,
                child: FilledButton(
                  onPressed: () {
                    final parsed = double.tryParse(
                      controller.text.trim().replaceAll(',', '.'),
                    );
                    if (parsed != null && parsed > 20 && parsed < 300) {
                      setState(() {
                        _weightSeries.add(parsed);
                      });
                    }
                    Navigator.of(sheetContext).pop();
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

    final double currentWeight =
        _weightSeries.isNotEmpty ? _weightSeries.last : (profile?.weightKg ?? 76.0);
    final double firstWeight =
        _weightSeries.isNotEmpty ? _weightSeries.first : currentWeight;
    final double delta = currentWeight - firstWeight;
    final String deltaPrefix = delta >= 0 ? '+' : '';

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
                    Text('İlerleme', style: text.titleLarge),
                    Text(
                      'Son ${_weightSeries.length} hafta',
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
                      const labels = ['Kilo', 'Ölçüler', 'Güç'];
                      final selected = index == _selectedCategory;
                      return Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          onTap: () => setState(() => _selectedCategory = index),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppSpacing.touch,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? colors.primaryContainer
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.input),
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
                                'Güncel kilo',
                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    _formatTr(currentWeight),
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
                              borderRadius: BorderRadius.circular(AppRadius.full),
                            ),
                            child: Text(
                              '$deltaPrefix${_formatTr(delta)} kg / ${_weightSeries.length} hf',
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
                            values: _weightSeries,
                            lineColor: colors.primary,
                            fillColor: colors.primaryContainer,
                            gridColor: colors.outlineVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'H1 (${_formatTr(firstWeight)})',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'H${(_weightSeries.length / 2).ceil().clamp(1, _weightSeries.length)}',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'H${_weightSeries.length} (${_formatTr(currentWeight)})',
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
                              'Haftalık hacim',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text('14.280 kg', style: text.titleLarge),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '+%6 geçen hafta',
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
                            Text('32 seans', style: text.titleLarge),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '5 günlük seri',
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
                          Text('Kişisel rekorlar', style: text.titleMedium),
                          Icon(
                            Icons.emoji_events_outlined,
                            size: 20,
                            color: colors.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const _PrRow('Bench Press', '80 kg × 5'),
                      const _PrRow('Squat', '110 kg × 5'),
                      const _PrRow('Barbell Row', '75 kg × 8'),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  height: AppSpacing.buttonHeight,
                  child: FilledButton.icon(
                    onPressed: _openAddMeasurementSheet,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Ölçü ekle'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: widget.currentTabIndex,
        onSelect: widget.onTabSelected ?? (_) {},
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
  });

  final List<double> values;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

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
          ..color = isLast ? lineColor : Colors.white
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
