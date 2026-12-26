import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/meal_labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/features/sync/application/background_sync_controller.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/nutrition/application/nutrition_providers.dart';
import 'package:ascendfit/features/nutrition/presentation/food_picker_sheet.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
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

  Future<void> _copyYesterdayMeal(MealType meal) async {
    final repo = ref.read(foodLogRepositoryProvider);
    final yesterday = DateTime(_day.year, _day.month, _day.day - 1);
    final prevEntries = await repo.getForDay(yesterday);
    final matching = [
      for (final e in prevEntries)
        if (e.meal == meal) e,
    ];
    if (matching.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dün bu öğünde kayıt bulunamadı.')),
        );
      }
      return;
    }
    for (final e in matching) {
      await repo.add(
        FoodLogEntry(
          loggedOn: _day,
          meal: meal,
          foodId: e.foodId,
          name: e.name,
          grams: e.grams,
          kcal: e.kcal,
          proteinG: e.proteinG,
          carbsG: e.carbsG,
          fatG: e.fatG,
        ),
      );
    }
    ref.invalidate(foodLogProvider);
    ref.read(backgroundSyncControllerProvider).triggerIfConsented();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${matching.length} besin dünden kopyalandı.')),
      );
    }
  }

  Future<void> _editEntryGrams(FoodLogEntry entry) async {
    if (entry.id == null || entry.grams <= 0) return;
    final ctrl = TextEditingController(
      text: ((entry.grams * 10).round() / 10).toString(),
    );
    final newGrams = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(entry.name),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Miktar (${AppStrings.gram})',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim().replaceAll(',', '.'));
              if (v != null && v > 0 && v <= 5000) {
                Navigator.of(ctx).pop(v);
              }
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    );
    // Wait for dialog exit transition before disposing the controller.
    Future<void>.delayed(const Duration(milliseconds: 350), ctrl.dispose);
    if (newGrams == null || !mounted) return;
    final factor = newGrams / entry.grams;
    await ref.read(foodLogRepositoryProvider).update(
      FoodLogEntry(
        id: entry.id,
        loggedOn: entry.loggedOn,
        meal: entry.meal,
        foodId: entry.foodId,
        name: entry.name,
        grams: newGrams,
        kcal: entry.kcal * factor,
        proteinG: entry.proteinG * factor,
        carbsG: entry.carbsG * factor,
        fatG: entry.fatG * factor,
      ),
    );
    ref.invalidate(foodLogProvider);
    ref.read(backgroundSyncControllerProvider).triggerIfConsented();
  }

  @override
  Widget build(BuildContext context) {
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
    final entries =
        ref.watch(foodLogProvider(_day)).value ?? const <FoodLogEntry>[];
    final totals = MacroTotals.of(entries);

    final int goalKcal = target?.kcal ?? 0;
    final int eatenKcal = totals.kcal.round();
    final int deltaKcal = goalKcal - eatenKcal;
    final bool overKcal = goalKcal > 0 && deltaKcal < 0;
    final int proteinGoal = target?.proteinG ?? 0;
    final int carbsGoal = target?.carbsG ?? 0;
    final int fatGoal = target?.fatG ?? 0;
    final int waterMl = ref.watch(waterIntakeProvider(_day)).value ?? 0;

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
                                overKcal
                                    ? 'Aşılan Kalori'
                                    : AppStrings.remainingKcal,
                                style: text.bodySmall?.copyWith(
                                  color: overKcal
                                      ? colors.error
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    formatThousands(deltaKcal.abs()),
                                    style: text.headlineMedium?.copyWith(
                                      color: overKcal
                                          ? colors.error
                                          : colors.primary,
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        size: 20,
                        color: colors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Su: $waterMl ml (${(waterMl / 250).round()} bardak)',
                          style: text.bodyMedium,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: '-250 ml',
                        onPressed: waterMl <= 0
                            ? null
                            : () => adjustWaterIntake(ref, _day, -250),
                        icon: const Icon(Icons.remove_rounded, size: 18),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: '+250 ml',
                        onPressed: () => adjustWaterIntake(ref, _day, 250),
                        icon: const Icon(Icons.add_rounded, size: 18),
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
                      onCopyYesterday: () => _copyYesterdayMeal(meal),
                      onEdit: _editEntryGrams,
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
    required this.onCopyYesterday,
    required this.onEdit,
    required this.onDelete,
  });

  final MealType meal;
  final List<FoodLogEntry> entries;
  final VoidCallback onAdd;
  final VoidCallback onCopyYesterday;
  final ValueChanged<FoodLogEntry> onEdit;
  final ValueChanged<FoodLogEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final sectionKcal = entries
        .fold<double>(0, (sum, e) => sum + e.kcal)
        .round();
    final sectionP = entries
        .fold<double>(0, (sum, e) => sum + e.proteinG)
        .round();
    final sectionC = entries
        .fold<double>(0, (sum, e) => sum + e.carbsG)
        .round();
    final sectionF = entries
        .fold<double>(0, (sum, e) => sum + e.fatG)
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    if (entries.isNotEmpty)
                      Text(
                        '${sectionP}P · ${sectionC}K · ${sectionF}Y',
                        style: text.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Dünden kopyala',
                    onPressed: onCopyYesterday,
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                  ),
                  TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(AppStrings.addAction),
                  ),
                ],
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
                      child: InkWell(
                        onTap: () => onEdit(e),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.name, style: text.bodyMedium),
                            Text(
                              '${formatDecimal((e.grams * 10).round() / 10)} ${AppStrings.gram} · dokunup düzenle',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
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
