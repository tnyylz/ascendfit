import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/app_typography.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:ascendfit/core/widgets/notice_card.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/features/sync/application/background_sync_controller.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/domain/nutrition/weight_trend_evaluator.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String _formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

String _signed(double value) {
  final sign = value > 0 ? '+' : (value < 0 ? '\u2212' : '');
  return '$sign${formatOneDecimal(value.abs())}';
}

List<double> _values(
  List<BodyMeasurement> list,
  double? Function(BodyMeasurement) pick,
) {
  return [
    for (final m in list)
      if (pick(m) != null) pick(m)!,
  ];
}

String _trendMessage(WeightTrendEvaluation trend) {
  final recent = formatOneDecimal(trend.recentWeekAvgKg ?? 0);
  return switch (trend.status) {
    WeightTrendStatus.oppositeDirection =>
      'Son 7 günlük ortalaman ($recent kg) hedefinle ters yönde ilerliyor. Kalori hedefini güncellemen önerilir.',
    WeightTrendStatus.tooSlow =>
      'Kilo değişimin yavaşladı (son 7 gün ortalaması $recent kg). Kalori hedefini güncellemek ister misin?',
    WeightTrendStatus.tooFast =>
      'Kilo değişimin hedeflenenden hızlı ilerliyor (son 7 gün ortalaması $recent kg). Kalori hedefini dengeleyebilirsin.',
    _ =>
      'Güncel kilon ($recent kg) başlangıca göre ≥ 2 kg değişti. Kalori hedefini yeni kilona göre güncelleyebilirsin.',
  };
}

Future<void> _applyWeightTrend(
  BuildContext context,
  WidgetRef ref,
  UserSetup setup,
  WeightTrendEvaluation trend,
) async {
  final nextWeight = ((trend.recentWeekAvgKg! * 10).round() / 10).clamp(
    SafetyLimits.minWeightKg,
    SafetyLimits.maxWeightKg,
  );
  final p = setup.profile;
  final updatedProfile = UserProfile(
    sex: p.sex,
    age: p.age,
    heightCm: p.heightCm,
    weightKg: nextWeight,
    bodyFatPct: p.bodyFatPct,
    activityLevel: p.activityLevel,
    goal: p.goal,
  );
  final target = calculateNutritionTarget(updatedProfile);
  await ref
      .read(profileRepositoryProvider)
      .saveSetup(UserSetup(profile: updatedProfile, training: setup.training));
  await ref.read(nutritionRepositoryProvider).saveTarget(target);
  ref.invalidate(setupProvider);
  ref.invalidate(latestTargetProvider);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Günlük hedef ${target.kcal} kcal olarak güncellendi.')),
    );
  }
}

/// Content of the "Measurements" category of the progress screen.
class MeasurementsTab extends ConsumerWidget {
  const MeasurementsTab({super.key});

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    double initialWeight,
  ) async {
    final result = await showModalBottomSheet<BodyMeasurement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MeasurementSheet(initialWeight: initialWeight),
    );
    if (result == null || !context.mounted) return;
    await ref.read(measurementRepositoryProvider).add(result);
    ref.read(backgroundSyncControllerProvider).triggerIfConsented();
    if (!context.mounted) return;
    ref.invalidate(measurementsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colors;
    final text = context.textStyles;
    final list =
        ref.watch(measurementsProvider).value ?? const <BodyMeasurement>[];
    final setup = ref.watch(setupProvider).value;
    final profileWeight = setup?.profile.weightKg;
    final initialWeight = list.isNotEmpty
        ? list.last.weightKg
        : (profileWeight ?? 70.0);
    final trend = setup == null
        ? null
        : evaluateWeightTrend(
            goal: setup.profile.goal,
            baselineWeightKg: setup.profile.weightKg,
            measurements: list,
          );

    final tiles = <(String, List<double>, String)>[
      (
        AppStrings.fieldWeight,
        _values(list, (m) => m.weightKg),
        AppStrings.unitKg,
      ),
      (
        AppStrings.fieldWaist,
        _values(list, (m) => m.waistCm),
        AppStrings.unitCm,
      ),
      (
        AppStrings.fieldChest,
        _values(list, (m) => m.chestCm),
        AppStrings.unitCm,
      ),
      (AppStrings.fieldArm, _values(list, (m) => m.armCm), AppStrings.unitCm),
      (
        AppStrings.fieldThigh,
        _values(list, (m) => m.thighCm),
        AppStrings.unitCm,
      ),
    ];

    final newestFirst = list.reversed.toList();
    final shown = newestFirst.take(30).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.latestMeasurements, style: text.titleMedium),
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - AppSpacing.md) / 2;
                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: [
                      for (final t in tiles)
                        SizedBox(
                          width: width,
                          child: _Tile(label: t.$1, values: t.$2, unit: t.$3),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (setup != null &&
            trend != null &&
            trend.shouldSuggestRecalculation &&
            trend.recentWeekAvgKg != null) ...[
          NoticeCard(
            tone: NoticeTone.warning,
            text: _trendMessage(trend),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _applyWeightTrend(context, ref, setup, trend),
              child: const Text('Kalori Hedefini Güncelle'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        PrimaryButton(
          label: AppStrings.addMeasurement,
          onPressed: () => _add(context, ref, initialWeight),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.measurementHistory, style: text.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (shown.isEmpty)
                Text(
                  AppStrings.noMeasurements,
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                for (var i = 0; i < shown.length; i++) ...[
                  if (i > 0) const Divider(),
                  _HistoryRow(
                    measurement: shown[i],
                    older: i + 1 < newestFirst.length
                        ? newestFirst[i + 1]
                        : null,
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.values, required this.unit});

  final String label;
  final List<double> values;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final hasValue = values.isNotEmpty;
    final delta = values.length >= 2 ? values.last - values.first : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hasValue ? '${formatOneDecimal(values.last)} $unit' : '\u2014',
            style: text.titleMedium?.tabular,
          ),
          if (delta != null)
            Text(
              '${_signed(delta)} $unit',
              style: text.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant)
                  .tabular,
            ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.measurement, required this.older});

  final BodyMeasurement measurement;
  final BodyMeasurement? older;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final m = measurement;

    final details = [
      if (m.waistCm != null)
        '${AppStrings.fieldWaist} ${formatDecimal(m.waistCm!)}',
      if (m.chestCm != null)
        '${AppStrings.fieldChest} ${formatDecimal(m.chestCm!)}',
      if (m.armCm != null) '${AppStrings.fieldArm} ${formatDecimal(m.armCm!)}',
      if (m.thighCm != null)
        '${AppStrings.fieldThigh} ${formatDecimal(m.thighCm!)}',
    ].join(' \u00b7 ');
    final delta = older == null ? null : m.weightKg - older!.weightKg;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_formatDate(m.measuredAt), style: text.bodyMedium),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${formatOneDecimal(m.weightKg)} ${AppStrings.unitKg}',
                style: text.labelLarge?.tabular,
              ),
              if (delta != null)
                Text(
                  '${_signed(delta)} ${AppStrings.unitKg}',
                  style: text.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)
                      .tabular,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MeasurementSheet extends StatefulWidget {
  const _MeasurementSheet({required this.initialWeight});

  final double initialWeight;

  @override
  State<_MeasurementSheet> createState() => _MeasurementSheetState();
}

class _MeasurementSheetState extends State<_MeasurementSheet> {
  late final TextEditingController _weight;
  final TextEditingController _waist = TextEditingController();
  final TextEditingController _chest = TextEditingController();
  final TextEditingController _arm = TextEditingController();
  final TextEditingController _thigh = TextEditingController();
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _weight = TextEditingController(text: formatDecimal(widget.initialWeight));
  }

  @override
  void dispose() {
    _weight.dispose();
    _waist.dispose();
    _chest.dispose();
    _arm.dispose();
    _thigh.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c) {
    final t = c.text.trim().replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  /// An empty optional field is fine. A filled field must be a number in range.
  bool _optionalOk(TextEditingController c, double min, double max) {
    if (c.text.trim().isEmpty) return true;
    final v = _parse(c);
    return v != null && v >= min && v <= max;
  }

  void _save() {
    final weight = _parse(_weight);
    final ok =
        weight != null &&
        weight >= SafetyLimits.minWeightKg &&
        weight <= SafetyLimits.maxWeightKg &&
        _optionalOk(_waist, 20, 250) &&
        _optionalOk(_chest, 30, 250) &&
        _optionalOk(_arm, 10, 100) &&
        _optionalOk(_thigh, 20, 150);
    if (!ok) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(
      BodyMeasurement(
        measuredAt: DateTime.now(),
        weightKg: weight,
        waistCm: _parse(_waist),
        chestCm: _parse(_chest),
        armCm: _parse(_arm),
        thighCm: _parse(_thigh),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController c,
    String unit, {
    bool optional = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: InputDecoration(
          labelText: label,
          suffixText: unit,
          hintText: optional ? AppStrings.optionalHint : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.addMeasurement, style: text.titleLarge),
            const SizedBox(height: AppSpacing.md),
            _field(
              AppStrings.fieldWeight,
              _weight,
              AppStrings.unitKg,
              optional: false,
            ),
            _field(AppStrings.fieldWaist, _waist, AppStrings.unitCm),
            _field(AppStrings.fieldChest, _chest, AppStrings.unitCm),
            _field(AppStrings.fieldArm, _arm, AppStrings.unitCm),
            _field(AppStrings.fieldThigh, _thigh, AppStrings.unitCm),
            if (_invalid) ...[
              const NoticeCard(
                text: AppStrings.invalidValue,
                tone: NoticeTone.error,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            PrimaryButton(label: AppStrings.saveAction, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
