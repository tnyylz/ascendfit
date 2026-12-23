import 'dart:math' as math;

import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/nutrition/application/nutrition_providers.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({
    super.key,
    this.onStartWorkout,
    this.onAddMealTap,
    this.onLogWeightTap,
  });

  final VoidCallback? onStartWorkout;
  final VoidCallback? onAddMealTap;
  final VoidCallback? onLogWeightTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = context.textStyles;
    final setup = ref.watch(setupProvider).value;
    NutritionTarget? target = ref.watch(latestTargetProvider).value;
    if (target == null && setup != null) {
      try {
        target = calculateNutritionTarget(setup.profile);
      } on InvalidProfileException {
        target = null;
      }
    }
    final program = ref.watch(activeProgramProvider).value;

    final int targetKcal = target?.kcal ?? 0;
    final todayEntries =
        ref.watch(foodLogProvider(dateOnly(DateTime.now()))).value ??
        const <FoodLogEntry>[];
    final MacroTotals totals = MacroTotals.of(todayEntries);
    final int consumedKcal = totals.kcal.round();
    final int deltaKcal = targetKcal - consumedKcal;
    final bool overKcal = targetKcal > 0 && deltaKcal < 0;
    final double ratio = targetKcal > 0
        ? (consumedKcal / targetKcal).clamp(0.0, 1.0)
        : 0.0;
    final int pct = (ratio * 100).round();

    final int proteinGoal = target?.proteinG ?? 0;
    final int carbsGoal = target?.carbsG ?? 0;
    final int fatGoal = target?.fatG ?? 0;

    final int proteinNow = totals.proteinG.round();
    final int carbsNow = totals.carbsG.round();
    final int fatNow = totals.fatG.round();

    final recommendedIndex = ref.watch(recommendedDayIndexProvider);
    final completedToday = ref.watch(completedTodayProvider);
    final ProgramDay? todayDay = (program != null && program.days.isNotEmpty)
        ? program.days[recommendedIndex.clamp(0, program.days.length - 1)]
        : null;
    final String dayTitle = (program != null && todayDay != null)
        ? programDayLabel(program, todayDay)
        : '\u00dcst V\u00fccut A';
    final List<ProgramExercise> exercises = todayDay?.exercises ?? const [];

    final measurements = ref.watch(measurementsProvider).value;
    final double? latestWeight =
        (measurements != null && measurements.isNotEmpty)
        ? measurements.last.weightKg
        : setup?.profile.weightKg;
    final String lastWeightText = latestWeight != null
        ? 'Son: ${formatDecimal(latestWeight)} kg'
        : '\u2014';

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bug\u00fcn',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _greetingForHour(DateTime.now().hour),
                            style: text.titleLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 18,
                              color: colors.secondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                ref.watch(workoutStreakProvider) > 0
                                    ? '${ref.watch(workoutStreakProvider)} g\u00fcnl\u00fck seri'
                                    : 'Bug\u00fcn ba\u015fla',
                                style: text.labelSmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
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
                          Expanded(
                            child: Text(
                              'G\u00fcnl\u00fck Beslenme',
                              style: text.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              overKcal
                                  ? '${-deltaKcal} kcal fazla'
                                  : '$deltaKcal kcal kald\u0131',
                              style: text.bodySmall?.copyWith(
                                color: overKcal
                                    ? colors.error
                                    : colors.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          SizedBox(
                            width: 112,
                            height: 112,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(112, 112),
                                  painter: _CalorieRingPainter(
                                    progress: ratio,
                                    trackColor: colors.outlineVariant,
                                    progressColor: colors.primary,
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('%$pct', style: text.titleLarge),
                                    Text(
                                      'hedef',
                                      style: text.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Al\u0131nan kalori',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  '$consumedKcal',
                                  style: text.headlineMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '/ $targetKcal kcal hedef',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _MacroBarRow(
                        label: 'Protein',
                        current: proteinNow,
                        goal: proteinGoal,
                        color: colors.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _MacroBarRow(
                        label: 'Karbonhidrat',
                        current: carbsNow,
                        goal: carbsGoal,
                        color: colors.secondary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _MacroBarRow(
                        label: 'Ya\u011f',
                        current: fatNow,
                        goal: fatGoal,
                        color: colors.tertiary,
                      ),
                    ],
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  completedToday
                                      ? 'Bug\u00fcn tamamland\u0131 \u2713 \u00b7 S\u0131radaki'
                                      : 'Bug\u00fcn\u00fcn antrenman\u0131',
                                  style: text.labelMedium?.copyWith(
                                    color: colors.primary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  dayTitle,
                                  style: text.titleLarge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                              border: Border.all(color: colors.outlineVariant),
                            ),
                            child: Text(
                              '${exercises.isEmpty ? 5 : exercises.length} egzersiz',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (exercises.isNotEmpty)
                        ...exercises.take(5).map((ex) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    exerciseDisplayName(ex.exerciseId),
                                    style: text.bodyLarge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  '${ex.sets}\u00d7${ex.repMin}',
                                  style: text.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        })
                      else ...[
                        const _SampleExerciseRow('Bench Press', '4\u00d78'),
                        const _SampleExerciseRow(
                          'Incline Dumbbell Press',
                          '3\u00d710',
                        ),
                        const _SampleExerciseRow('Barbell Row', '4\u00d78'),
                        const _SampleExerciseRow('Lateral Raise', '3\u00d715'),
                        const _SampleExerciseRow(
                          'Triceps Pushdown',
                          '3\u00d712',
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        height: AppSpacing.buttonHeight,
                        child: FilledButton.icon(
                          onPressed: onStartWorkout,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Antrenman\u0131 ba\u015flat'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.restaurant_rounded,
                        title: 'Yemek ekle',
                        subtitle: '\u00d6\u011f\u00fcn kaydet',
                        onTap: onAddMealTap ?? () {},
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.monitor_weight_outlined,
                        title: 'Kilo gir',
                        subtitle: lastWeightText,
                        onTap: onLogWeightTap ?? () {},
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SampleExerciseRow extends StatelessWidget {
  const _SampleExerciseRow(this.name, this.setsReps);

  final String name;
  final String setsReps;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              name,
              style: text.bodyLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            setsReps,
            style: text.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

String _greetingForHour(int hour) {
  if (hour >= 5 && hour < 12) return 'G\u00fcnayd\u0131n';
  if (hour >= 12 && hour < 18) return '\u0130yi g\u00fcnler';
  return '\u0130yi ak\u015famlar';
}

class _MacroBarRow extends StatelessWidget {
  const _MacroBarRow({
    required this.label,
    required this.current,
    required this.goal,
    required this.color,
  });

  final String label;
  final int current;
  final int goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final double value = goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  Container(
                    width: AppSpacing.sm,
                    height: AppSpacing.sm,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      label,
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$current / $goal g',
              style: text.labelMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: LinearProgressIndicator(
            value: value,
            minHeight: AppSpacing.sm,
            backgroundColor: colors.surfaceContainerLow,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 24, color: colors.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 10.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
