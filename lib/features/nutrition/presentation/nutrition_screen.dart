import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/app_bottom_nav.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _MealEntry {
  const _MealEntry(this.name, this.portion, this.kcal);

  final String name;
  final String portion;
  final int kcal;
}

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({
    super.key,
    this.currentTabIndex = 2,
    this.onTabSelected,
  });

  final int currentTabIndex;
  final ValueChanged<int>? onTabSelected;

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  int _dayOffset = 0;

  final Map<String, List<_MealEntry>> _meals = {
    'Kahvaltı': [
      const _MealEntry('Yulaf ezmesi', '60 g', 230),
      const _MealEntry('Muz', '1 adet', 105),
      const _MealEntry('Yumurta', '2 adet', 150),
    ],
    'Öğle': [
      const _MealEntry('Tavuk göğsü', '150 g', 248),
      const _MealEntry('Pirinç pilavı', '1 porsiyon', 210),
    ],
    'Akşam': [
      const _MealEntry('Yoğurt', '200 g', 130),
      const _MealEntry('Ayran', '250 ml', 217),
    ],
    'Ara öğün': [],
  };

  String get _dayLabel {
    if (_dayOffset == 0) return 'Bugün';
    if (_dayOffset < 0) return '${_dayOffset.abs()} gün önce';
    return '$_dayOffset gün sonra';
  }

  void _openAddMealSheet(String mealName) {
    final nameController = TextEditingController();
    final portionController = TextEditingController(text: '1 porsiyon');
    final kcalController = TextEditingController(text: '250');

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
              Text('$mealName — Öğün Ekle', style: context.textStyles.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Besin adı'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: portionController,
                decoration: const InputDecoration(labelText: 'Miktar / porsiyon'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: kcalController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Kalori (kcal)'),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: AppSpacing.buttonHeight,
                child: FilledButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    final kcal = int.tryParse(kcalController.text.trim()) ?? 0;
                    if (name.isEmpty || kcal <= 0) return;
                    setState(() {
                      _meals[mealName] = [
                        ...(_meals[mealName] ?? const []),
                        _MealEntry(name, portionController.text.trim(), kcal),
                      ];
                    });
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
    final target = ref.watch(latestTargetProvider).value;

    final int goalKcal = target?.kcal ?? 2800;
    final int totalMealsKcal = _meals.values
        .expand((list) => list)
        .fold<int>(0, (sum, item) => sum + item.kcal);
    final int remainingKcal = (goalKcal - totalMealsKcal).clamp(0, goalKcal);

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
                    Text('Beslenme', style: text.titleLarge),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => _dayOffset--),
                            icon: const Icon(Icons.chevron_left_rounded, size: 20),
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
                            icon: const Icon(Icons.chevron_right_rounded, size: 20),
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
                    color: colors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kalan kalori',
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
                                    '$remainingKcal',
                                    style: text.headlineMedium?.copyWith(
                                      color: colors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'kcal',
                                    style: text.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Text(
                            '$totalMealsKcal / $goalKcal kcal',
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
                              label: 'Protein',
                              current: (proteinGoal * 0.58).round(),
                              goal: proteinGoal,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _MiniMacroProgress(
                              label: 'Karb.',
                              current: (carbsGoal * 0.59).round(),
                              goal: carbsGoal,
                              color: colors.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _MiniMacroProgress(
                              label: 'Yağ',
                              current: (fatGoal * 0.60).round(),
                              goal: fatGoal,
                              color: colors.tertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ..._meals.entries.map((entry) {
                  final items = entry.value;
                  final sectionKcal =
                      items.fold<int>(0, (sum, e) => sum + e.kcal);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(entry.key, style: text.titleMedium),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    '$sectionKcal kcal',
                                    style: text.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: () => _openAddMealSheet(entry.key),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Ekle'),
                              ),
                            ],
                          ),
                          if (items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.xs,
                              ),
                              child: Text(
                                'Henüz öğün eklenmedi.',
                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            )
                          else
                            ...items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.sm,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(item.name, style: text.bodyLarge),
                                        Text(
                                          item.portion,
                                          style: text.bodySmall?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${item.kcal} kcal',
                                      style: text.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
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
            backgroundColor: colors.surfaceContainerLow,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$current / $goal g',
          style: text.labelSmall?.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
