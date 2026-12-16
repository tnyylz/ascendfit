import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/meal_labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/features/sync/application/background_sync_controller.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/nutrition/application/nutrition_providers.dart';
import 'package:ascendfit/features/nutrition/presentation/food_picker_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  int _dayOffset = 0;

  DateTime get _day {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + _dayOffset);
  }

  String get _dayLabel {
    if (_dayOffset == 0) return AppStrings.dayToday;
    if (_dayOffset == -1) return AppStrings.dayYesterday;
    if (_dayOffset == 1) return AppStrings.dayTomorrow;
    return AppStrings.dayOffset(_dayOffset);
  }

  Future<void> _addFood(MealType meal) async {
    final entry = await showFoodPickerSheet(context, meal: meal, day: _day);
    if (entry == null || !mounted) return;
    await ref.read(foodLogRepositoryProvider).add(entry);
    ref.invalidate(foodLogProvider);
    ref.read(backgroundSyncControllerProvider).triggerIfConsented();
  }

  Future<void> _deleteEntry(FoodLogEntry entry) async {
    final id = entry.id;
    if (id == null) return;
    await ref.read(foodLogRepositoryProvider).delete(id);
    ref.invalidate(foodLogProvider);
    ref.read(backgroundSyncControllerProvider).triggerIfConsented();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final target = ref.watch(latestTargetProvider).value;
    final entries =
        ref.watch(foodLogProvider(_day)).value ?? const <FoodLogEntry>[];
    final totals = MacroTotals.of(entries);

    final int goalKcal = target?.kcal ?? 2800;
    final int eatenKcal = totals.kcal.round();
    final int remainingKcal = (goalKcal - eatenKcal).clamp(0, goalKcal);
    final int proteinGoal = target?.proteinG ?? 170;
    final int carbsGoal = target?.carbsG ?? 350;
    final int fatGoal = target?.fatG ?? 80;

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
                    Text(AppStrings.nutritionTitle, style: text.titleLarge),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => _dayOffset--),
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              size: 20,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: Text(_dayLabel, style: text.labelSmall),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => _dayOffset++),
                            icon: const Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.remainingKcal,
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
                                    formatThousands(remainingKcal),
                                    style: text.headlineMedium?.copyWith(
                                      color: colors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    AppStrings.kcal,
                                    style: text.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            '${formatThousands(eatenKcal)} / ${formatThousands(goalKcal)} ${AppStrings.kcal}',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniMacroProgress(
                              label: AppStrings.protein,
                              current: totals.proteinG.round(),
                              goal: proteinGoal,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _MiniMacroProgress(
                              label: AppStrings.carbsShort,
                              current: totals.carbsG.round(),
                              goal: carbsGoal,
                              color: colors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _MiniMacroProgress(
                              label: AppStrings.fat,
                              current: totals.fatG.round(),
                              goal: fatGoal,
                              color: colors.error,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final meal in MealType.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _MealSection(
                      meal: meal,
                      entries: [
                        for (final e in entries)
                          if (e.meal == meal) e,
                      ],
                      onAdd: () => _addFood(meal),
                      onDelete: _deleteEntry,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MealSection extends StatelessWidget {
  const _MealSection({
    required this.meal,
    required this.entries,
    required this.onAdd,
    required this.onDelete,
  });

  final MealType meal;
  final List<FoodLogEntry> entries;
  final VoidCallback onAdd;
  final ValueChanged<FoodLogEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final sectionKcal = entries
        .fold<double>(0, (sum, e) => sum + e.kcal)
        .round();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(mealLabel(meal), style: text.titleMedium),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '$sectionKcal ${AppStrings.kcal}',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(AppStrings.addAction),
              ),
            ],
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Text(
                AppStrings.emptyMeal,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            )
          else
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.name, style: text.bodyMedium),
                          Text(
                            '${formatDecimal((e.grams * 10).round() / 10)} ${AppStrings.gram}',
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${e.kcal.round()} ${AppStrings.kcal}',
                      style: text.labelMedium,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: AppStrings.deleteAction,
                      onPressed: () => onDelete(e),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _MiniMacroProgress extends StatelessWidget {
  const _MiniMacroProgress({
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: AppSpacing.sm,
              height: AppSpacing.sm,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: LinearProgressIndicator(
            value: value,
            minHeight: AppSpacing.sm,
            backgroundColor: colors.outlineVariant,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$current / $goal ${AppStrings.gram}',
          style: text.labelSmall?.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
