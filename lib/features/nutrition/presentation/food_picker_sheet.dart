import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/meal_labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/core/widgets/pills.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/nutrition/food_search.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet: search the catalog, pick a food, enter the amount.
/// Returns the entry to save, or null if the sheet was dismissed.
Future<FoodLogEntry?> showFoodPickerSheet(
  BuildContext context, {
  required MealType meal,
  required DateTime day,
}) {
  return showModalBottomSheet<FoodLogEntry>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FoodPickerSheet(meal: meal, day: day),
  );
}

class _FoodPickerSheet extends StatefulWidget {
  const _FoodPickerSheet({required this.meal, required this.day});

  final MealType meal;
  final DateTime day;

  @override
  State<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<_FoodPickerSheet> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _grams = TextEditingController();
  String _query = '';
  FoodItem? _selected;

  @override
  void dispose() {
    _search.dispose();
    _grams.dispose();
    super.dispose();
  }

  double? get _gramsValue {
    final v = double.tryParse(_grams.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0 || v > 5000) return null;
    return v;
  }

  void _select(FoodItem food) {
    setState(() {
      _selected = food;
      _grams.text = formatDecimal(food.servingGrams);
    });
  }

  void _setGrams(double grams) {
    setState(() => _grams.text = formatDecimal(grams));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final available = media.size.height - media.viewInsets.bottom;
    final food = _selected;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        media.viewInsets.bottom + AppSpacing.md,
      ),
      child: SizedBox(
        height: available * 0.7,
        child: food == null ? _buildList(context) : _buildDetail(context, food),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final results = searchFoods(_query);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.mealSheetTitle(mealLabel(widget.meal)),
          style: text.titleMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: AppStrings.foodSearchHint,
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: results.isEmpty
              ? Center(
                  child: Text(
                    AppStrings.foodNotFound,
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final f = results[index];
                    final servingKcal = (f.kcal100 * f.servingGrams / 100)
                        .round();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(f.name),
                      subtitle: Text(
                        '${f.servingLabel} \u00b7 $servingKcal ${AppStrings.kcal}',
                      ),
                      onTap: () => _select(f),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDetail(BuildContext context, FoodItem food) {
    final text = context.textStyles;
    final grams = _gramsValue;
    final factor = (grams ?? 0) / 100;

    String oneDecimal(double v) => formatDecimal((v * 10).round() / 10);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() => _selected = null),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: AppStrings.back,
            ),
            Expanded(child: Text(food.name, style: text.titleMedium)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _grams,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: AppStrings.amountLabel,
            suffixText: AppStrings.gram,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FilterPill(
              label: food.servingLabel,
              selected: grams == food.servingGrams,
              onTap: () => _setGrams(food.servingGrams),
            ),
            FilterPill(
              label: '100 ${AppStrings.gram}',
              selected: grams == 100,
              onTap: () => _setGrams(100),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Stat(
              value: '${(food.kcal100 * factor).round()}',
              label: AppStrings.kcal,
            ),
            _Stat(
              value: oneDecimal(food.protein100 * factor),
              label: AppStrings.protein,
            ),
            _Stat(
              value: oneDecimal(food.carbs100 * factor),
              label: AppStrings.carbs,
            ),
            _Stat(
              value: oneDecimal(food.fat100 * factor),
              label: AppStrings.fat,
            ),
          ],
        ),
        const Spacer(),
        PrimaryButton(
          label: AppStrings.addToMeal,
          onPressed: grams == null
              ? null
              : () => Navigator.of(context).pop(
                  FoodLogEntry.fromFood(
                    food,
                    loggedOn: widget.day,
                    meal: widget.meal,
                    grams: grams,
                  ),
                ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Column(
      children: [
        Text(value, style: text.titleMedium),
        Text(
          label,
          style: text.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
