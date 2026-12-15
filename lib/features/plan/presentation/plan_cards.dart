import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_colors.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:ascendfit/core/widgets/macro_donut.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/training/week_schedule.dart';
import 'package:material_ui/material_ui.dart';

/// "Daily target" card: kcal donut and the three macros.
/// Used on the onboarding summary and on the home screen.
class NutritionTargetCard extends StatelessWidget {
  const NutritionTargetCard({super.key, required this.target, this.goalChip});

  final NutritionTarget target;

  /// Small tag in the card header, for example the goal name.
  final String? goalChip;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(AppStrings.dailyTarget, style: text.titleMedium),
              ),
              if (goalChip != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    goalChip!,
                    style: text.labelMedium?.copyWith(color: scheme.primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              MacroDonut(
                kcal: target.kcal,
                proteinG: target.proteinG,
                carbsG: target.carbsG,
                fatG: target.fatG,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  children: [
                    MacroLegendRow(
                      color: colors.protein,
                      label: AppStrings.protein,
                      grams: target.proteinG,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MacroLegendRow(
                      color: colors.carbs,
                      label: AppStrings.carbs,
                      grams: target.carbsG,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MacroLegendRow(
                      color: colors.fat,
                      label: AppStrings.fat,
                      grams: target.fatG,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Weekly program" card: one row per training day.
class WeeklyProgramCard extends StatelessWidget {
  const WeeklyProgramCard({super.key, required this.program, this.meta});

  final WorkoutProgram program;

  /// Small text on the right of the header, for example "4 gün / 60 dk".
  final String? meta;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final weekdays = weekdaysFor(program.days.length);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(AppStrings.weeklyProgram, style: text.titleMedium),
              ),
              if (meta != null)
                Text(
                  meta!,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < program.days.length; i++) ...[
            if (i > 0) const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Container(
                    constraints: const BoxConstraints(minWidth: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      weekdayShort(weekdays[i]),
                      textAlign: TextAlign.center,
                      style: text.labelMedium?.copyWith(color: scheme.primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      programDayLabel(program, program.days[i]),
                      style: text.bodyMedium,
                    ),
                  ),
                  Icon(
                    Icons.fitness_center_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
