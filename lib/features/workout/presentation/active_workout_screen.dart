import 'dart:async';
import 'dart:math' as math;

import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/app_typography.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:ascendfit/core/widgets/selectable_surface.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:ascendfit/domain/training/progression_engine.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:ascendfit/features/workout/application/active_workout_controller.dart';
import 'package:ascendfit/features/progress/application/progress_providers.dart';
import 'package:ascendfit/features/workout/application/workout_providers.dart';
import 'package:ascendfit/features/workout/presentation/exercise_detail_screen.dart';
import 'package:ascendfit/features/workout/presentation/exercise_motion_demo.dart';
import 'package:ascendfit/features/workout/presentation/rest_timer_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String _formatClock(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = two(d.inMinutes.remainder(60));
  final s = two(d.inSeconds.remainder(60));
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

String _reasonText(SuggestionReason reason) => switch (reason) {
  SuggestionReason.firstTime => AppStrings.suggestionFirst,
  SuggestionReason.increaseWeight => AppStrings.suggestionIncrease,
  SuggestionReason.addReps => AppStrings.suggestionAddReps,
  SuggestionReason.repeat => AppStrings.suggestionRepeat,
  SuggestionReason.reduceWeight => AppStrings.suggestionReduce,
};

enum _ExitChoice { stay, leave, discard }

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({
    super.key,
    required this.day,
    this.resumeSessionId,
  });

  final ProgramDay day;
  final String? resumeSessionId;

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  late final ActiveWorkoutController _c;
  final TextEditingController _kg = TextEditingController();
  final TextEditingController _reps = TextEditingController();
  Timer? _clock;
  bool _showDemo = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _c = ActiveWorkoutController(
      repository: ref.read(workoutRepositoryProvider),
      day: widget.day,
      resumeSessionId: widget.resumeSessionId,
    )..addListener(_refresh);
    _c.init().then((_) {
      if (mounted) _fillInputs();
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _clock?.cancel();
    _c.removeListener(_refresh);
    _c.dispose();
    _kg.dispose();
    _reps.dispose();
    super.dispose();
  }

  int? _rir;
  late final DateTime _openedAt = DateTime.now();

  /// Puts the target for the next set into the input fields.
  void _fillInputs() {
    if (_c.exercises.isEmpty) return;
    final e = _c.current;
    final target = _c.nextTarget(e);
    final equipment = _c.equipmentOf(e.exerciseId);
    final bodyweight =
        equipment == Equipment.bodyweight || equipment == Equipment.pullUpBar;
    final kg = target.weightKg ?? (bodyweight ? 0.0 : null);
    setState(() {
      _kg.text = kg == null ? '' : formatDecimal(kg);
      _reps.text = '${target.reps}';
      _rir = e.targetRir;
    });
  }

  double? get _kgValue {
    final raw = _kg.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw);
    return (v == null || v < 0 || v > 1000) ? null : v;
  }

  int? get _repsValue {
    final v = int.tryParse(_reps.text.trim());
    return (v == null || v < 1 || v > 100) ? null : v;
  }

  bool get _canComplete => !_busy && _kgValue != null && _repsValue != null;

  void _stepKg(double direction) {
    final step = ProgressionRules.increment(
      _c.equipmentOf(_c.current.exerciseId),
    );
    final value = ((_kgValue ?? 0) + direction * step).clamp(0.0, 1000.0);
    setState(() => _kg.text = formatDecimal(value));
  }

  void _stepReps(int direction) {
    final value = ((_repsValue ?? 0) + direction).clamp(1, 100);
    setState(() => _reps.text = '$value');
  }

  Future<void> _completeSet() async {
    final weight = _kgValue;
    final reps = _repsValue;
    if (weight == null || reps == null || _busy) return;
    setState(() => _busy = true);
    final exercise = _c.current;
    try {
      await _c.logSet(weightKg: weight, reps: reps, rir: _rir);
    } finally {
      _busy = false;
    }
    if (!mounted) return;
    _fillInputs();

    final done = _c.setsFor(exercise.exerciseId).length;
    final exerciseDone = done >= exercise.sets;
    final isFinal = _c.isLastExercise && exerciseDone;
    if (isFinal) return;

    final next = _c.nextTarget(exercise);
    final hint = !exerciseDone
        ? AppStrings.nextSetHint(
            next.weightKg == null ? '-' : formatDecimal(next.weightKg!),
            next.reps,
          )
        : AppStrings.nextExerciseHint(
            exerciseDisplayName(_c.exercises[_c.currentIndex + 1].exerciseId),
          );
    await showRestTimerSheet(
      context,
      seconds: exercise.restSeconds,
      setNumber: done,
      hint: hint,
    );
    if (!mounted) return;
    if (exerciseDone && !_c.isLastExercise) {
      _c.goTo(_c.currentIndex + 1);
      _fillInputs();
    }
  }

  Future<void> _undo() async {
    if (_busy) return;
    _busy = true;
    try {
      await _c.undoLastSet();
    } finally {
      _busy = false;
    }
    if (mounted) _fillInputs();
  }

  void _goTo(int index) {
    _c.goTo(index);
    _fillInputs();
  }

  Future<void> _finish() async {
    if (_busy) return;
    _busy = true;
    final sets = _c.totalSets;
    final volume = _c.volumeKg;
    final duration = DateTime.now().difference(_c.startedAt);
    if (sets == 0) {
      await _c.discard();
    } else {
      await _c.finish();
    }
    ref.invalidate(lastPerformanceProvider);
    ref.invalidate(recentWorkoutSessionsProvider);
    if (!mounted) return;
    if (sets > 0) {
      await showDialog<void>(
        context: context,
        builder: (_) =>
            _SummaryDialog(duration: duration, sets: sets, volumeKg: volume),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmExit() async {
    final choice = await showDialog<_ExitChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.exitTitle),
        content: const Text(AppStrings.exitBody),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_ExitChoice.discard),
            child: Text(
              AppStrings.exitDiscard,
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(_ExitChoice.leave),
            child: const Text(AppStrings.exitLeave),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(_ExitChoice.stay),
            child: const Text(AppStrings.exitStay),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == _ExitChoice.discard) {
      await _c.discard();
      ref.invalidate(lastPerformanceProvider);
      ref.invalidate(recentWorkoutSessionsProvider);
      if (mounted) Navigator.of(context).pop();
    } else if (choice == _ExitChoice.leave) {
      Navigator.of(context).pop();
    }
  }

  void _openDetail() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExerciseDetailScreen(exerciseId: _c.current.exerciseId),
      ),
    );
  }

  Future<void> _openPlateCalculator() async {
    final target = _kgValue ?? 60.0;
    final breakdown = calculateBarbellPlates(target);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final text = Theme.of(ctx).textTheme;
        final colors = Theme.of(ctx).colorScheme;
        final platesText = breakdown.platesPerSide.isEmpty
            ? 'Sadece boş bar (${breakdown.barKg.round()} kg)'
            : breakdown.platesPerSide
                  .map((p) => p == p.roundToDouble() ? '${p.round()} kg' : '$p kg')
                  .join(' + ');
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
                Text('Plaka Hesaplayıcı', style: text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Hedef: ${formatDecimal(target)} kg (Bar: ${breakdown.barKg.round()} kg)',
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Her iki tarafa takılacak plakalar:', style: text.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(platesText, style: text.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Elde edilen toplam: ${formatDecimal(breakdown.achievedTotalKg)} kg',
                  style: text.bodySmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editExerciseNote() async {
    final id = _c.current.exerciseId;
    final currentNote = ref.read(exerciseNotesProvider).value?[id] ?? '';
    final ctrl = TextEditingController(text: currentNote);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${exerciseDisplayName(id)} Notu'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Örn. Koltuk seviyesi 4, dirsekler içeride',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    // Wait for dialog exit transition before disposing the controller.
    Future<void>.delayed(const Duration(milliseconds: 350), ctrl.dispose);
    if (saved == null || !mounted) return;
    await ref.read(exerciseNotesProvider.notifier).setNote(id, saved);
  }

  Future<void> _swapExercise() async {
    final setup = ref.read(setupProvider).value;
    final equipment =
        setup?.training.equipment ?? Equipment.values.toSet();
    final alts = alternativeExercises(
      exerciseId: _c.current.exerciseId,
      equipment: equipment,
    );
    if (!mounted) return;
    final selectedId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final text = Theme.of(ctx).textTheme;
        final colors = Theme.of(ctx).colorScheme;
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
                Text('Alternatif Hareket Seç', style: text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                if (alts.isEmpty)
                  Text(
                    'Mevcut ekipmanlarla uyumlu başka alternatif bulunamadı.',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: alts.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final alt = alts[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(exerciseDisplayName(alt.id)),
                          subtitle: Text(equipmentLabel(alt.equipment)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(ctx).pop(alt.id),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (selectedId == null || !mounted) return;
    await _c.replaceCurrentExercise(selectedId);
    _fillInputs();
  }

  @override
  Widget build(BuildContext context) {
    if (_c.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_c.error != null || _c.exercises.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(AppStrings.loadFailed),
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    label: AppStrings.back,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final scheme = context.colors;
    final text = context.textStyles;
    final exercise = _c.current;
    final nextExercise = _c.isLastExercise
        ? null
        : _c.exercises[_c.currentIndex + 1];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.md,
                      AppSpacing.screen,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: scheme.surface,
                          clipBehavior: Clip.antiAlias,
                          shape: CircleBorder(
                            side: BorderSide(color: scheme.outlineVariant),
                          ),
                          child: InkWell(
                            onTap: _confirmExit,
                            child: const SizedBox(
                              width: AppSpacing.touch,
                              height: AppSpacing.touch,
                              child: Icon(Icons.expand_more_rounded, size: 24),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                exerciseDisplayName(exercise.exerciseId),
                                style: text.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${AppStrings.exerciseOf(_c.currentIndex + 1, _c.exercises.length)} \u00b7 ${_formatClock(DateTime.now().difference(DateTime.now().difference(_c.startedAt) > const Duration(hours: 4) ? _openedAt : _c.startedAt))}',
                                style: text.bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant)
                                    .tabular,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _swapExercise,
                          tooltip: 'Hareketi değiştir',
                          icon: const Icon(Icons.swap_horiz_rounded),
                        ),
                        TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            backgroundColor: scheme.primaryContainer,
                            foregroundColor: scheme.primary,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                          ),
                          child: const Text(AppStrings.finishAction),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screen,
                      ),
                      children: [
                        _buildDemoCard(context),
                        const SizedBox(height: AppSpacing.md),
                        _buildSetTable(context),
                        const SizedBox(height: AppSpacing.md),
                        _buildInputCard(context),
                        const SizedBox(height: AppSpacing.md),
                        if (_c.currentIndex > 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => _goTo(_c.currentIndex - 1),
                              icon: const Icon(Icons.chevron_left_rounded),
                              label: const Text(AppStrings.previousExercise),
                            ),
                          ),
                        if (nextExercise != null)
                          SelectableSurface(
                            selected: false,
                            onTap: () => _goTo(_c.currentIndex + 1),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppStrings.nextExerciseCard(
                                      exerciseDisplayName(
                                        nextExercise.exerciseId,
                                      ),
                                    ),
                                    style: text.bodyLarge,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.sm,
                      AppSpacing.screen,
                      AppSpacing.lg,
                    ),
                    child: PrimaryButton(
                      label: AppStrings.completeSet,
                      onPressed: _canComplete ? _completeSet : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDemoCard(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _showDemo = !_showDemo),
                    icon: Icon(
                      _showDemo
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _showDemo ? AppStrings.hideDemo : AppStrings.showDemo,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: _openPlateCalculator,
                tooltip: 'Plaka hesaplayıcı',
                icon: const Icon(Icons.calculate_outlined),
              ),
              IconButton(
                onPressed: _editExerciseNote,
                tooltip: 'Hareket notu',
                icon: const Icon(Icons.note_alt_outlined),
              ),
              IconButton(
                onPressed: _openDetail,
                tooltip: AppStrings.howTo,
                icon: const Icon(Icons.info_outline_rounded),
              ),
            ],
          ),
          if ((ref.watch(exerciseNotesProvider).value?[_c.current.exerciseId] ??
                  '')
              .isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                0,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Not: ${ref.watch(exerciseNotesProvider).value![_c.current.exerciseId]}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          if (_showDemo)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                0,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: ExerciseMotionDemo(
                exerciseId: _c.current.exerciseId,
                height: 140,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSetTable(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final e = _c.current;
    final logged = _c.setsFor(e.exerciseId);
    final previous = _c.previousFor(e.exerciseId);
    final rowCount = math.max(e.sets, logged.length + 1);
    final headerStyle = text.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    Widget headerCell(String label, int flex) => Expanded(
      flex: flex,
      child: Text(label, textAlign: TextAlign.center, style: headerStyle),
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  AppStrings.colSet,
                  textAlign: TextAlign.center,
                  style: headerStyle,
                ),
              ),
              headerCell(AppStrings.colPrevious, 3),
              headerCell(AppStrings.colKg, 2),
              headerCell(AppStrings.colReps, 2),
              const SizedBox(width: 40),
            ],
          ),
          const Divider(),
          for (var i = 0; i < rowCount; i++)
            _buildSetRow(context, i, logged, previous),
        ],
      ),
    );
  }

  Widget _buildSetRow(
    BuildContext context,
    int i,
    List<LoggedSet> logged,
    List<LoggedSet> previous,
  ) {
    final scheme = context.colors;
    final text = context.textStyles;
    final done = i < logged.length;
    final isCurrent = i == logged.length;
    final prevSet = i < previous.length ? previous[i] : null;

    final prevText = prevSet == null
        ? '\u2014'
        : '${formatDecimal(prevSet.weightKg)} \u00d7 ${prevSet.reps}';
    String kgText = '\u2014';
    String repsText = '\u2014';
    if (done) {
      kgText = formatDecimal(logged[i].weightKg);
      repsText = '${logged[i].reps}';
    } else if (isCurrent) {
      if (_kg.text.isNotEmpty) kgText = _kg.text;
      if (_reps.text.isNotEmpty) repsText = _reps.text;
    }

    final muted = scheme.onSurfaceVariant;
    final valueStyle = text.bodyMedium
        ?.copyWith(color: (done || isCurrent) ? scheme.onSurface : muted)
        .tabular;

    Widget cell(String value, int flex, TextStyle? style) => Expanded(
      flex: flex,
      child: Text(value, textAlign: TextAlign.center, style: style),
    );

    Widget? trailing;
    if (done) {
      final icon = Icon(
        Icons.check_circle_rounded,
        color: scheme.primary,
        size: 22,
      );
      trailing = i == logged.length - 1
          ? IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: AppStrings.undoSet,
              onPressed: _busy ? null : _undo,
              icon: icon,
            )
          : icon;
    } else if (isCurrent) {
      trailing = Icon(
        Icons.play_arrow_rounded,
        color: scheme.primary,
        size: 22,
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: isCurrent ? scheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '${i + 1}',
              textAlign: TextAlign.center,
              style: valueStyle,
            ),
          ),
          cell(prevText, 3, text.bodySmall?.copyWith(color: muted).tabular),
          cell(kgText, 2, valueStyle),
          cell(repsText, 2, valueStyle),
          SizedBox(width: 40, child: trailing),
        ],
      ),
    );
  }

  Widget _buildInputCard(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final e = _c.current;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _StepperInput(
                  label: AppStrings.colKg,
                  controller: _kg,
                  decimal: true,
                  minusLabel: AppStrings.decreaseKg,
                  plusLabel: AppStrings.increaseKg,
                  onMinus: () => _stepKg(-1),
                  onPlus: () => _stepKg(1),
                  onChanged: _refresh,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StepperInput(
                  label: AppStrings.colReps,
                  controller: _reps,
                  decimal: false,
                  minusLabel: AppStrings.decreaseReps,
                  plusLabel: AppStrings.increaseReps,
                  onMinus: () => _stepReps(-1),
                  onPlus: () => _stepReps(1),
                  onChanged: _refresh,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text(
                'RIR (Cepte kalan tekrar)',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                'Hedef: ${e.targetRir}',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final value in const [0, 1, 2, 3, 4])
                ChoiceChip(
                  label: Text(value == 4 ? '4+' : '$value'),
                  selected: _rir == value,
                  onSelected: (_) => setState(() {
                    _rir = _rir == value ? null : value;
                  }),
                ),
            ],
          ),
          if (_c.setsFor(e.exerciseId).isEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _reasonText(_c.suggestionFor(e).reason),
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepperInput extends StatelessWidget {
  const _StepperInput({
    required this.label,
    required this.controller,
    required this.decimal,
    required this.minusLabel,
    required this.plusLabel,
    required this.onMinus,
    required this.onPlus,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool decimal;
  final String minusLabel;
  final String plusLabel;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onChanged;

  OutlineInputBorder _border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            _RoundButton(
              icon: Icons.remove_rounded,
              label: minusLabel,
              onTap: onMinus,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.numberWithOptions(decimal: decimal),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(decimal ? r'[0-9.,]' : r'[0-9]'),
                  ),
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (_) => onChanged(),
                style: text.titleMedium?.tabular,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 4,
                  ),
                  border: _border(scheme.outlineVariant),
                  enabledBorder: _border(scheme.outlineVariant),
                  focusedBorder: _border(scheme.primary, 1.5),
                ),
              ),
            ),
            _RoundButton(
              icon: Icons.add_rounded,
              label: plusLabel,
              onTap: onPlus,
            ),
          ],
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        clipBehavior: Clip.antiAlias,
        shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 22, color: scheme.onSurface),
          ),
        ),
      ),
    );
  }
}

class _SummaryDialog extends StatelessWidget {
  const _SummaryDialog({
    required this.duration,
    required this.sets,
    required this.volumeKg,
  });

  final Duration duration;
  final int sets;
  final double volumeKg;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.bodyMedium),
          Text(value, style: text.titleMedium?.tabular),
        ],
      ),
    );

    return AlertDialog(
      title: const Text(AppStrings.workoutDone),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(AppStrings.statDuration, _formatClock(duration)),
          row(AppStrings.statSets, '$sets'),
          row(
            AppStrings.statVolume,
            '${formatThousands(volumeKg.round())} ${AppStrings.unitKg}',
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.closeAction),
        ),
      ],
    );
  }
}
