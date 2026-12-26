import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/l10n/muscle_labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/app_colors.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/exercise_catalog.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:ascendfit/features/workout/application/workout_providers.dart';
import 'package:ascendfit/features/workout/presentation/exercise_guides.dart';
import 'package:ascendfit/features/workout/presentation/exercise_motion_demo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colors;
    final text = context.textStyles;
    final exercise = ExerciseCatalog.byId[exerciseId];
    final guide = exerciseGuides[exerciseId];
    final history =
        ref.watch(lastPerformanceProvider(exerciseId)).value ??
        const <LoggedSet>[];
    final setup = ref.watch(setupProvider).value;
    final excluded =
        ref.watch(excludedExercisesProvider).value ?? const <String>{};
    final isExcluded = excluded.contains(exerciseId);
    final equipment = setup?.training.equipment ?? Equipment.values.toSet();
    final alternatives = alternativeExercises(
      exerciseId: exerciseId,
      equipment: equipment,
      excludedExerciseIds: excluded,
    ).take(4).toList();

    Widget chip(String label, {bool strong = false}) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: strong
            ? scheme.primaryContainer
            : Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: strong ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: Text(
        label,
        style: (strong ? text.labelMedium : text.bodySmall)?.copyWith(
          color: strong ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    );

    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleMedium),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                Row(
                  children: [
                    Material(
                      color: scheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: CircleBorder(
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      child: InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const SizedBox(
                          width: AppSpacing.touch,
                          height: AppSpacing.touch,
                          child: Icon(Icons.arrow_back_rounded, size: 24),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        exerciseDisplayName(exerciseId),
                        style: text.titleLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExerciseMotionDemo(exerciseId: exerciseId, height: 156),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final query =
                                  '${exerciseDisplayName(exerciseId)} exercise proper form';
                              final uri = Uri.https(
                                'www.youtube.com',
                                '/results',
                                {'search_query': query},
                              );
                              final launched = await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                              if (!launched && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'YouTube bağlantısı açılamadı.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 18,
                            ),
                            label: const Text("YouTube'da Formu İzle"),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              await ref
                                  .read(excludedExercisesProvider.notifier)
                                  .toggle(exerciseId);
                              if (setup != null) {
                                final nextExcluded =
                                    ref
                                        .read(excludedExercisesProvider)
                                        .value ??
                                    const <String>{};
                                final physique =
                                    PhysiqueGoals.byId(
                                      setup.training.physiqueId,
                                    ) ??
                                    PhysiqueGoals.generalFitness;
                                final program = generateProgram(
                                  daysPerWeek: setup.training.daysPerWeek,
                                  experience: setup.training.experience,
                                  physique: physique,
                                  equipment: setup.training.equipment,
                                  maxSessionMinutes:
                                      setup.training.maxSessionMinutes,
                                  excludedExerciseIds: nextExcluded,
                                );
                                await ref
                                    .read(programRepositoryProvider)
                                    .saveActiveProgram(
                                      program,
                                      name: setup.training.physiqueId,
                                    );
                                ref.invalidate(activeProgramProvider);
                                await ref.read(activeProgramProvider.future);
                              }
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isExcluded
                                        ? 'Hareket programa geri eklendi ve program güncellendi.'
                                        : 'Hareket programdan çıkarıldı ve program güncellendi.',
                                  ),
                                ),
                              );
                            },
                            icon: Icon(
                              isExcluded
                                  ? Icons.add_circle_outline_rounded
                                  : Icons.block_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isExcluded
                                  ? 'Hariç tutuldu (Geri al)'
                                  : 'Programdan hariç tut',
                            ),
                          ),
                        ],
                      ),
                      if (exercise != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            chip(
                              AppStrings.mainMuscle(
                                muscleLabel(exercise.primary),
                              ),
                              strong: true,
                            ),
                            for (final m in exercise.secondary)
                              chip(muscleLabel(m)),
                            chip(equipmentLabel(exercise.equipment)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (guide == null)
                  section(
                    AppStrings.howTo,
                    Text(
                      AppStrings.noGuide,
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else ...[
                  section(
                    AppStrings.howTo,
                    Column(
                      children: [
                        for (var i = 0; i < guide.steps.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == guide.steps.length - 1
                                  ? 0
                                  : AppSpacing.md,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: AppSpacing.lg,
                                  height: AppSpacing.lg,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: text.labelMedium?.copyWith(
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(
                                    guide.steps[i],
                                    style: text.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  section(
                    AppStrings.commonMistakes,
                    Column(
                      children: [
                        for (final m in guide.mistakes)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 20,
                                  color: context.appColors.warning,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(m, style: text.bodyMedium),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (alternatives.isNotEmpty)
                  section(
                    AppStrings.alternatives,
                    Column(
                      children: [
                        for (var i = 0; i < alternatives.length; i++) ...[
                          if (i > 0) const Divider(),
                          InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ExerciseDetailScreen(
                                  exerciseId: alternatives[i].id,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          exerciseDisplayName(
                                            alternatives[i].id,
                                          ),
                                          style: text.bodyLarge,
                                        ),
                                        Text(
                                          equipmentLabel(
                                            alternatives[i].equipment,
                                          ),
                                          style: text.bodySmall?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                section(
                  AppStrings.lastSets,
                  history.isEmpty
                      ? Text(
                          AppStrings.noHistory,
                          style: text.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final s in history)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs,
                                ),
                                child: Text(
                                  AppStrings.setLine(
                                    s.setNo,
                                    formatDecimal(s.weightKg),
                                    s.reps,
                                  ),
                                  style: text.bodyMedium,
                                ),
                              ),
                          ],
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
