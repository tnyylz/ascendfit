import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/features/workout/presentation/active_workout_screen.dart';
import 'package:material_ui/material_ui.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  int _selectedDayIndex = 0;

  static const _fallbackExercises = [
    ('Bench Press', '4 × 8', 'Göğüs'),
    ('Incline Dumbbell Press', '3 × 10', 'Üst Göğüs'),
    ('Barbell Row', '4 × 8', 'Sırt'),
    ('Lateral Raise', '3 × 15', 'Omuz'),
    ('Triceps Pushdown', '3 × 12', 'Arka Kol'),
  ];

  Future<void> _startWorkout(
    WorkoutProgram? program,
    ProgramDay? selected,
  ) async {
    if (program == null || selected == null) return;
    final repo = ref.read(workoutRepositoryProvider);
    var active = await repo.getActiveSession();
    // An old unfinished session (more than 12 hours) is dropped.
    if (active != null &&
        DateTime.now().difference(active.startedAt) >
            const Duration(hours: 12)) {
      await repo.discardSession(active.id);
      active = null;
    }
    var day = selected;
    final activeDayIndex = active?.dayIndex;
    if (activeDayIndex != null) {
      for (final d in program.days) {
        if (d.index == activeDayIndex) day = d;
      }
    }
    final resumeId = active?.id;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ActiveWorkoutScreen(day: day, resumeSessionId: resumeId),
      ),
    );
  }

  void _showNotice(String title, String message) {
    final text = context.textStyles;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(message, style: text.bodyMedium),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final setup = ref.watch(setupProvider).value;
    final program = ref.watch(activeProgramProvider).value;

    final int daysPerWeek = setup?.training.daysPerWeek ?? 4;
    final String expText = setup?.training != null
        ? experienceLabel(setup!.training.experience)
        : 'Klasik Fizik';

    final List<ProgramDay> days = program?.days ?? const [];
    final int safeIndex = days.isEmpty
        ? 0
        : _selectedDayIndex.clamp(0, days.length - 1);
    final ProgramDay? activeDay = days.isNotEmpty ? days[safeIndex] : null;

    final String dayLabel = (program != null && activeDay != null)
        ? programDayLabel(program, activeDay)
        : 'Üst Vücut A';
    final int estMinutes = activeDay?.estimatedMinutes ?? 60;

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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Programım', style: text.titleLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '$expText • ${AppStrings.daysMeta(daysPerWeek)}',
                          style: text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Text(
                        '4. Hafta',
                        style: text.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 68,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: days.isEmpty ? 4 : days.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final selected = index == safeIndex;
                      final shortLabel = days.isNotEmpty
                          ? programDayLabel(program!, days[index])
                          : 'Gün ${index + 1}';

                      return InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        onTap: () => setState(() => _selectedDayIndex = index),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 76),
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          decoration: BoxDecoration(
                            color: selected
                                ? colors.primary
                                : colors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(
                              AppRadius.input,
                            ),
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Gün ${index + 1}',
                                style: text.labelSmall?.copyWith(
                                  color: selected
                                      ? colors.onPrimary
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                shortLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall?.copyWith(
                                  color: selected
                                      ? colors.onPrimary
                                      : colors.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Seçili gün • Gün ${safeIndex + 1}',
                                style: text.labelMedium?.copyWith(
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(dayLabel, style: text.titleLarge),
                            ],
                          ),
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
                              '~$estMinutes dk',
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (activeDay != null && activeDay.exercises.isNotEmpty)
                        ...activeDay.exercises.map((ex) {
                          return _ExerciseRow(
                            title: exerciseDisplayName(ex.exerciseId),
                            setsReps: '${ex.sets} × ${ex.repMin}',
                            tag: ex.muscle.name,
                          );
                        })
                      else
                        ..._fallbackExercises.map(
                          (item) => _ExerciseRow(
                            title: item.$1,
                            setsReps: item.$2,
                            tag: item.$3,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  height: AppSpacing.buttonHeight,
                  child: FilledButton.icon(
                    onPressed: () => _startWorkout(program, activeDay),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Antrenmanı başlat'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => _showNotice(
                    'Programı düzenle',
                    'Gün ve egzersiz düzenleme ekranı bir sonraki adımda bağlanacak.',
                  ),
                  child: const Text('Programı düzenle'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.title,
    required this.setsReps,
    required this.tag,
  });

  final String title;
  final String setsReps;
  final String tag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: AppSpacing.touch,
            height: AppSpacing.touch,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.input),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Icon(
              Icons.play_circle_outline_rounded,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      setsReps,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      child: Text(
                        tag,
                        style: text.labelSmall?.copyWith(color: colors.primary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
