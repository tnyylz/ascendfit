import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:ascendfit/features/sync/application/background_sync_controller.dart';
import 'package:ascendfit/features/workout/application/workout_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> showEditSetupSheet(
  BuildContext context,
  WidgetRef ref,
  UserSetup current,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _EditSetupSheet(ref: ref, current: current),
  );
  return saved == true;
}

class _EditSetupSheet extends StatefulWidget {
  const _EditSetupSheet({required this.ref, required this.current});

  final WidgetRef ref;
  final UserSetup current;

  @override
  State<_EditSetupSheet> createState() => _EditSetupSheetState();
}

class _EditSetupSheetState extends State<_EditSetupSheet> {
  late double _weightKg;
  late Goal _goal;
  late ActivityLevel _activityLevel;
  late ExperienceLevel _experience;
  late int _daysPerWeek;
  late int _maxSessionMinutes;
  late Set<Equipment> _equipment;
  late String _physiqueId;
  bool _saving = false;
  String? _errorText;

  static const _sessionOptions = [30, 45, 60, 75, 90];

  @override
  void initState() {
    super.initState();
    _weightKg = widget.current.profile.weightKg;
    _goal = widget.current.profile.goal;
    _activityLevel = widget.current.profile.activityLevel;
    _experience = widget.current.training.experience;
    _daysPerWeek = widget.current.training.daysPerWeek;
    _maxSessionMinutes = _sessionOptions.contains(
      widget.current.training.maxSessionMinutes,
    )
        ? widget.current.training.maxSessionMinutes
        : 60;
    _equipment = {...widget.current.training.equipment};
    _physiqueId = widget.current.training.physiqueId;
  }

  Future<void> _save() async {
    final p = widget.current.profile;
    final updatedProfile = UserProfile(
      sex: p.sex,
      age: p.age,
      heightCm: p.heightCm,
      weightKg: _weightKg,
      bodyFatPct: p.bodyFatPct,
      activityLevel: _activityLevel,
      goal: _goal,
    );

    final issues = SafetyLimits.validate(updatedProfile);
    if (issues.isNotEmpty) {
      setState(() {
        _errorText = issues.contains(ProfileIssue.fatLossNotAdvisedUnderweight)
            ? 'BMI 18.5 altındayken yağ yakma hedefi güvenli değil.'
            : 'Girilen profil değerleri güvenlik sınırlarının dışında.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final updatedSetup = UserSetup(
        profile: updatedProfile,
        training: TrainingPreferences(
          experience: _experience,
          daysPerWeek: _daysPerWeek,
          maxSessionMinutes: _maxSessionMinutes,
          equipment: _equipment,
          physiqueId: _physiqueId,
        ),
      );

      final target = calculateNutritionTarget(updatedProfile);
      final physique =
          PhysiqueGoals.byId(updatedSetup.training.physiqueId) ??
          PhysiqueGoals.generalFitness;
      final excluded =
          widget.ref.read(excludedExercisesProvider).value ?? const <String>{};
      final program = generateProgram(
        daysPerWeek: _daysPerWeek,
        experience: _experience,
        physique: physique,
        equipment: _equipment,
        maxSessionMinutes: _maxSessionMinutes,
        excludedExerciseIds: excluded,
      );

      await widget.ref.read(profileRepositoryProvider).saveSetup(updatedSetup);
      await widget.ref.read(nutritionRepositoryProvider).saveTarget(target);
      await widget.ref
          .read(programRepositoryProvider)
          .saveActiveProgram(program, name: updatedSetup.training.physiqueId);

      if ((_weightKg - p.weightKg).abs() >= 0.1) {
        await widget.ref.read(measurementRepositoryProvider).add(
          BodyMeasurement(
            measuredAt: DateTime.now(),
            weightKg: _weightKg,
            bodyFatPct: updatedProfile.bodyFatPct,
          ),
        );
      }

      widget.ref.invalidate(setupProvider);
      widget.ref.invalidate(latestTargetProvider);
      widget.ref.invalidate(activeProgramProvider);
      widget.ref.read(backgroundSyncControllerProvider).triggerIfConsented();

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorText = 'Kaydedilemedi: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          bottomInset + AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hedef ve Programı Düzenle', style: text.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Değişiklikler günlük kalori hedefini ve haftalık antrenman programını günceller.',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Kilo', style: text.titleSmall),
                Row(
                  children: [
                    IconButton(
                      onPressed: _saving || _weightKg <= SafetyLimits.minWeightKg
                          ? null
                          : () => setState(() {
                              _weightKg = ((_weightKg - 0.5) * 10).round() / 10;
                            }),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${_weightKg.toStringAsFixed(1)} kg',
                      style: text.titleSmall,
                    ),
                    IconButton(
                      onPressed: _saving || _weightKg >= SafetyLimits.maxWeightKg
                          ? null
                          : () => setState(() {
                              _weightKg = ((_weightKg + 0.5) * 10).round() / 10;
                            }),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Hedef', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final g in Goal.values)
                  ChoiceChip(
                    label: Text(goalOptionTitle(g)),
                    selected: _goal == g,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _goal = g),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Aktivite Düzeyi', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final a in ActivityLevel.values)
                  ChoiceChip(
                    label: Text(_activityLabel(a)),
                    selected: _activityLevel == a,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _activityLevel = a),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Hedef Fizik', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final ph in PhysiqueGoals.all)
                  ChoiceChip(
                    label: Text(_physiqueLabel(ph.id)),
                    selected: _physiqueId == ph.id,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _physiqueId = ph.id),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Deneyim Seviyesi', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final level in ExperienceLevel.values)
                  ChoiceChip(
                    label: Text(experienceLabel(level)),
                    selected: _experience == level,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _experience = level),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Haftalık Gün Sayısı', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (var d = 2; d <= 6; d++)
                  ChoiceChip(
                    label: Text('$d gün'),
                    selected: _daysPerWeek == d,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _daysPerWeek = d),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Maksimum Seans Süresi', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final m in _sessionOptions)
                  ChoiceChip(
                    label: Text('$m dk'),
                    selected: _maxSessionMinutes == m,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _maxSessionMinutes = m),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Ekipmanlar', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final eq in Equipment.values)
                  if (eq != Equipment.bodyweight)
                    FilterChip(
                      label: Text(equipmentLabel(eq)),
                      selected: _equipment.contains(eq),
                      onSelected: _saving
                          ? null
                          : (selected) => setState(() {
                              if (selected) {
                                _equipment.add(eq);
                              } else {
                                _equipment.remove(eq);
                              }
                            }),
                    ),
              ],
            ),
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorText!,
                style: text.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Güncelleniyor...' : 'Kaydet ve Planı Güncelle'),
            ),
          ],
        ),
      ),
    );
  }
}

String _activityLabel(ActivityLevel level) => switch (level) {
  ActivityLevel.sedentary => 'Hareketsiz',
  ActivityLevel.light => 'Hafif',
  ActivityLevel.moderate => 'Orta',
  ActivityLevel.active => 'Aktif',
  ActivityLevel.veryActive => 'Çok Aktif',
};

String _physiqueLabel(String id) => switch (id) {
  'classic_physique' => 'Klasik Fizik',
  'athletic' => 'Atletik',
  'strong_muscular' => 'Güçlü & Kaslı',
  'lean_toned' => 'Fit & Tanımlı',
  'hourglass' => 'Kum Saati',
  _ => 'Genel Fitness',
};
