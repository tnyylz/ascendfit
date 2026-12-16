import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/meal_labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/core/widgets/pills.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/nutrition/food_catalog.dart';
import 'package:ascendfit/domain/nutrition/food_search.dart';
import 'package:ascendfit/features/nutrition/application/nutrition_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet: search the catalog + custom foods, pick a food, enter the amount.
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

class _FoodPickerSheet extends ConsumerStatefulWidget {
  const _FoodPickerSheet({required this.meal, required this.day});

  final MealType meal;
  final DateTime day;

  @override
  ConsumerState<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends ConsumerState<_FoodPickerSheet> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _grams = TextEditingController();
  String _query = '';
  FoodItem? _selected;
  bool _creatingCustom = false;

  final TextEditingController _customName = TextEditingController();
  final TextEditingController _customKcal100 = TextEditingController();
  final TextEditingController _customProtein100 = TextEditingController();
  final TextEditingController _customCarbs100 = TextEditingController();
  final TextEditingController _customFat100 = TextEditingController();
  final TextEditingController _customServingGrams = TextEditingController(
    text: '100',
  );
  bool _savingCustom = false;
  String? _customError;

  @override
  void dispose() {
    _search.dispose();
    _grams.dispose();
    _customName.dispose();
    _customKcal100.dispose();
    _customProtein100.dispose();
    _customCarbs100.dispose();
    _customFat100.dispose();
    _customServingGrams.dispose();
    super.dispose();
  }

  double? get _gramsValue {
    final v = double.tryParse(_grams.text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0 || v > 5000) return null;
    return v;
  }

  double? _parseNonNeg(TextEditingController c, {double max = 10000}) {
    final raw = c.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return 0;
    final v = double.tryParse(raw);
    if (v == null || v < 0 || v > max) return null;
    return v;
  }

  void _select(FoodItem food) {
    setState(() {
      _creatingCustom = false;
      _selected = food;
      _grams.text = formatDecimal(food.servingGrams);
    });
  }

  void _setGrams(double grams) {
    setState(() => _grams.text = formatDecimal(grams));
  }

  Future<void> _saveCustomFood() async {
    final name = _customName.text.trim();
    final kcal = _parseNonNeg(_customKcal100, max: 5000);
    final protein = _parseNonNeg(_customProtein100, max: 500);
    final carbs = _parseNonNeg(_customCarbs100, max: 500);
    final fat = _parseNonNeg(_customFat100, max: 500);
    final servingGrams = _parseNonNeg(_customServingGrams, max: 5000);

    if (name.isEmpty) {
      setState(() => _customError = 'Yemek adı zorunludur.');
      return;
    }
    if (kcal == null ||
        protein == null ||
        carbs == null ||
        fat == null ||
        servingGrams == null ||
        servingGrams <= 0) {
      setState(() => _customError = 'Geçerli kalori, makro ve porsiyon gir.');
      return;
    }

    setState(() {
      _savingCustom = true;
      _customError = null;
    });

    try {
      final created = await ref
          .read(customFoodRepositoryProvider)
          .add(
            name: name,
            kcal100: kcal,
            protein100: protein,
            carbs100: carbs,
            fat100: fat,
            servingLabel: '${formatDecimal(servingGrams)} ${AppStrings.gram}',
            servingGrams: servingGrams,
          );
      ref.invalidate(customFoodsProvider);
      if (!mounted) return;
      _customName.clear();
      _customKcal100.clear();
      _customProtein100.clear();
      _customCarbs100.clear();
      _customFat100.clear();
      _customServingGrams.text = '100';
      setState(() {
        _savingCustom = false;
        _creatingCustom = false;
        _selected = created;
        _grams.text = formatDecimal(created.servingGrams);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _savingCustom = false;
        _customError = 'Özel yemek kaydedilemedi.';
      });
    }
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
        height: available * 0.78,
        child: food != null
            ? _buildDetail(context, food)
            : _creatingCustom
            ? _buildCustomForm(context)
            : _buildList(context),
      ),
    );
  }

  Widget _buildCustomForm(BuildContext context) {
    final text = context.textStyles;
    final colors = context.colors;

    TextField numField(
      TextEditingController ctrl,
      String label, {
      String? suffix,
    }) {
      return TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: InputDecoration(labelText: label, suffixText: suffix),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _savingCustom
                  ? null
                  : () => setState(() {
                      _creatingCustom = false;
                      _customError = null;
                    }),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: AppStrings.back,
            ),
            Expanded(child: Text('Özel Yemek Ekle', style: text.titleMedium)),
          ],
        ),
        Expanded(
          child: ListView(
            children: [
              TextField(
                controller: _customName,
                decoration: const InputDecoration(
                  labelText: 'Yemek Adı',
                  hintText: 'Örn. Ev Yapımı Tavuk & Pirinç',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: numField(_customKcal100, '100g ${AppStrings.kcal}'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: numField(
                      _customServingGrams,
                      'Varsayılan Porsiyon',
                      suffix: AppStrings.gram,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: numField(
                      _customProtein100,
                      '100g ${AppStrings.protein}',
                      suffix: AppStrings.gram,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: numField(
                      _customCarbs100,
                      '100g ${AppStrings.carbs}',
                      suffix: AppStrings.gram,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: numField(
                      _customFat100,
                      '100g ${AppStrings.fat}',
                      suffix: AppStrings.gram,
                    ),
                  ),
                ],
              ),
              if (_customError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _customError!,
                  style: text.bodySmall?.copyWith(color: colors.error),
                ),
              ],
            ],
          ),
        ),
        PrimaryButton(
          label: _savingCustom ? 'Kaydediliyor...' : 'Kaydet ve Seç',
          onPressed: _savingCustom ? null : _saveCustomFood,
        ),
      ],
    );
  }

  Widget _buildList(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final customFoods =
        ref.watch(customFoodsProvider).value ?? const <FoodItem>[];
    final combined = <FoodItem>[...customFoods, ...FoodCatalog.all];
    final results = searchFoods(_query, catalog: combined);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.mealSheetTitle(mealLabel(widget.meal)),
                style: text.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _creatingCustom = true;
                _customError = null;
              }),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Özel Yemek'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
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
                    final isCustom = f.id.startsWith('custom_');
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(isCustom ? '${f.name} (Özel)' : f.name),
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
