import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/notice_card.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/training/progression_engine.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/profile/presentation/edit_setup_sheet.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/features/workout/application/workout_providers.dart';
import 'package:ascendfit/features/workout/presentation/active_workout_screen.dart';
import 'package:ascendfit/features/workout/presentation/exercise_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  int? _selectedDayIndex;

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
    // Ask the user before dropping or finishing an older unfinished session.
    if (active != null &&
        DateTime.now().difference(active.startedAt) >
            const Duration(hours: 12)) {
      if (!mounted) return;
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Yarım Kalan Antrenman'),
          content: Text(
            '12 saatten eski tamamlanmamış bir oturum (${active!.sets.length} set) bulundu. Ne yapmak istersin?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('cancel'),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('discard'),
              child: const Text('İptal Et'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('finish'),
              child: const Text('Bitir'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop('resume'),
              child: const Text('Devam Et'),
            ),
          ],
        ),
      );
      if (choice == null || choice == 'cancel' || !mounted) return;
      if (choice == 'discard') {
        await repo.discardSession(active.id);
        ref.invalidate(recentWorkoutSessionsProvider);
        active = null;
      } else if (choice == 'finish') {
        await repo.finishSession(active.id);
        ref.invalidate(lastPerformanceProvider);
        ref.invalidate(recentWorkoutSessionsProvider);
        active = null;
      }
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
    if (mounted) {
      setState(() => _selectedDayIndex = null);
    }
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
    final int recommendedIndex = ref.watch(recommendedDayIndexProvider);
    final bool completedToday = ref.watch(completedTodayProvider);
    final Set<int> completedThisWeek = ref.watch(completedDaysThisWeekProvider);
    final sessions =
        ref.watch(recentWorkoutSessionsProvider).value ?? const [];
    final finishedCount = sessions.where((s) => s.isFinished).length;
    final weekNumber = (finishedCount ~/ (daysPerWeek > 0 ? daysPerWeek : 1)) + 1;
    final suggestDeload = shouldSuggestDeload(sessions);
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final trainedWeekdays = <int>{
      for (final s in sessions)
        if (s.isFinished && !(s.endedAt ?? s.startedAt).isBefore(monday))
          (s.endedAt ?? s.startedAt).weekday - 1,
    };
    final int safeIndex = days.isEmpty
        ? 0
        : (_selectedDayIndex ?? recommendedIndex).clamp(0, days.length - 1);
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
                        '$weekNumber. Hafta',
                        style: text.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var wd = 0; wd < 7; wd++)
                      Container(
                        width: 38,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: trainedWeekdays.contains(wd)
                              ? colors.primaryContainer
                              : colors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: wd == now.weekday - 1
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              weekdayShort(wd),
                              style: text.labelSmall?.copyWith(
                                color: trainedWeekdays.contains(wd)
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Icon(
                              trainedWeekdays.contains(wd)
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 14,
                              color: trainedWeekdays.contains(wd)
                                  ? colors.primary
                                  : colors.outlineVariant,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (suggestDeload) ...[
                  const SizedBox(height: AppSpacing.md),
                  const NoticeCard(
                    tone: NoticeTone.warning,
                    text:
                        'Son 4 haftada yoğun antrenman yaptın. Toparlanma için bu hafta hacmi %30-40 azaltarak deload uygulaman önerilir.',
                  ),
                ],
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
                                completedThisWeek.contains(
                                      days.isNotEmpty
                                          ? days[index].index
                                          : index,
                                    )
                                    ? 'Gün ${index + 1} ✓'
                                    : 'Gün ${index + 1}',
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
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ExerciseDetailScreen(
                                  exerciseId: ex.exerciseId,
                                ),
                              ),
                            ),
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
                if (completedToday &&
                    program != null &&
                    sessions.any((s) => s.isFinished)) ...[
                  const NoticeCard(
                    tone: NoticeTone.warning,
                    text: 'Bugünkü antrenmanını tamamladın ✓',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    height: AppSpacing.buttonHeight,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final last = sessions.firstWhere((s) => s.isFinished);
                        final repo = ref.read(workoutRepositoryProvider);
                        await repo.reopenSession(last.id);
                        ref.invalidate(recentWorkoutSessionsProvider);
                        final matchedDay = program.days.firstWhere(
                          (d) => d.index == last.dayIndex,
                          orElse: () => program.days.first,
                        );
                        if (!context.mounted) return;
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ActiveWorkoutScreen(
                              day: matchedDay,
                              resumeSessionId: last.id,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Bugünkü antrenmanı düzenle'),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: AppSpacing.buttonHeight,
                    child: FilledButton.icon(
                      onPressed: () => _startWorkout(program, activeDay),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Antrenmanı başlat'),
                    ),
                  ),
                  if (program != null && sessions.any((s) => s.isFinished))
                    TextButton(
                      onPressed: () async {
                        final last = sessions.firstWhere((s) => s.isFinished);
                        final repo = ref.read(workoutRepositoryProvider);
                        await repo.reopenSession(last.id);
                        ref.invalidate(recentWorkoutSessionsProvider);
                        final matchedDay = program.days.firstWhere(
                          (d) => d.index == last.dayIndex,
                          orElse: () => program.days.first,
                        );
                        if (!context.mounted) return;
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ActiveWorkoutScreen(
                              day: matchedDay,
                              resumeSessionId: last.id,
                            ),
                          ),
                        );
                      },
                      child: const Text('Son antrenmanı düzenle'),
                    ),
                ],
                const SizedBox(height: AppSpacing.sm),
                if (setup != null)
                  TextButton(
                    onPressed: () => showEditSetupSheet(context, ref, setup),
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
    this.onTap,
  });

  final String title;
  final String setsReps;
  final String tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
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
      ),
    );
  }
}
