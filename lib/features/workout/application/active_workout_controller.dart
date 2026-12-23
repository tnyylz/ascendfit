import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/models/workout_program.dart';
import 'package:ascendfit/domain/repositories/workout_repository.dart';
import 'package:ascendfit/domain/training/exercise_catalog.dart';
import 'package:ascendfit/domain/training/progression_engine.dart';
import 'package:flutter/foundation.dart';

/// State and logic of one running workout. The screen only listens to it.
class ActiveWorkoutController extends ChangeNotifier {
  ActiveWorkoutController({
    required this.repository,
    required this.day,
    this.resumeSessionId,
  });

  final WorkoutRepository repository;
  final ProgramDay day;
  final String? resumeSessionId;

  bool loading = true;
  Object? error;
  String? sessionId;
  DateTime startedAt = DateTime.now();
  int currentIndex = 0;

  late final List<ProgramExercise> _exercises = List.of(day.exercises);
  final Map<String, List<LoggedSet>> _logged = {};
  final Map<String, List<LoggedSet>> _previous = {};

  List<ProgramExercise> get exercises => _exercises;
  ProgramExercise get current => exercises[currentIndex];
  bool get isLastExercise => currentIndex >= exercises.length - 1;

  List<LoggedSet> setsFor(String exerciseId) => _logged[exerciseId] ?? const [];
  List<LoggedSet> previousFor(String exerciseId) =>
      _previous[exerciseId] ?? const [];

  int get totalSets => _logged.values.fold(0, (sum, l) => sum + l.length);

  double get volumeKg => _logged.values.fold(
    0.0,
    (sum, l) => sum + l.fold(0.0, (inner, s) => inner + s.weightKg * s.reps),
  );

  Equipment equipmentOf(String exerciseId) =>
      ExerciseCatalog.byId[exerciseId]?.equipment ?? Equipment.machine;

  SetSuggestion suggestionFor(ProgramExercise e) => suggestNextSet(
    prescription: e,
    equipment: equipmentOf(e.exerciseId),
    lastSets: previousFor(e.exerciseId),
  );

  /// What to aim for on the next set of [e]. The first set follows the
  /// progression suggestion, later sets repeat the weight just lifted.
  ({double? weightKg, int reps}) nextTarget(ProgramExercise e) {
    final suggestion = suggestionFor(e);
    final done = setsFor(e.exerciseId);
    if (done.isEmpty) {
      return (weightKg: suggestion.weightKg, reps: suggestion.reps);
    }
    return (weightKg: done.last.weightKg, reps: suggestion.reps);
  }

  Future<void> init() async {
    try {
      final resumeId = resumeSessionId;
      if (resumeId != null) {
        final session = await repository.getSession(resumeId);
        if (session != null && !session.isFinished) sessionId = session.id;
      }
      sessionId ??= await repository.startSession(dayIndex: day.index);
      await _reload();
      for (final e in exercises) {
        _previous[e.exerciseId] = await repository.getLastPerformance(
          e.exerciseId,
        );
      }
      final firstOpen = exercises.indexWhere(
        (e) => setsFor(e.exerciseId).length < e.sets,
      );
      currentIndex = firstOpen == -1 ? exercises.length - 1 : firstOpen;
    } catch (e) {
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _reload() async {
    final id = sessionId;
    if (id == null) return;
    final session = await repository.getSession(id);
    if (session == null) return;
    startedAt = session.startedAt;
    _logged.clear();
    for (final s in session.sets) {
      _logged.putIfAbsent(s.exerciseId, () => []).add(s);
    }
    for (final list in _logged.values) {
      list.sort((a, b) => a.setNo.compareTo(b.setNo));
    }

    // Reconcile any in-session exercise swaps from logged sets when resuming.
    final knownIds = {for (final e in _exercises) e.exerciseId};
    for (final loggedId in _logged.keys) {
      if (knownIds.contains(loggedId)) continue;
      final muscle = ExerciseCatalog.byId[loggedId]?.primary;
      if (muscle == null) continue;
      final swapIdx = _exercises.indexWhere(
        (e) => e.muscle == muscle && !_logged.containsKey(e.exerciseId),
      );
      if (swapIdx != -1) {
        final old = _exercises[swapIdx];
        _exercises[swapIdx] = ProgramExercise(
          exerciseId: loggedId,
          muscle: old.muscle,
          isCompound: old.isCompound,
          sets: old.sets,
          repMin: old.repMin,
          repMax: old.repMax,
          restSeconds: old.restSeconds,
          targetRir: old.targetRir,
        );
        knownIds.add(loggedId);
      }
    }
  }

  Future<void> logSet({
    required double weightKg,
    required int reps,
    int? rir,
  }) async {
    final id = sessionId;
    if (id == null) return;
    final e = current;
    await repository.logSet(
      id,
      LoggedSet(
        exerciseId: e.exerciseId,
        setNo: setsFor(e.exerciseId).length + 1,
        weightKg: weightKg,
        reps: reps,
        rir: rir,
        completedAt: DateTime.now(),
      ),
    );
    await _reload();
    notifyListeners();
  }

  /// Swaps the current exercise in this session to [newExerciseId] and loads
  /// its previous performance history.
  Future<void> replaceCurrentExercise(String newExerciseId) async {
    if (_exercises.isEmpty) return;
    final cur = current;
    if (cur.exerciseId == newExerciseId) return;
    _exercises[currentIndex] = ProgramExercise(
      exerciseId: newExerciseId,
      muscle: cur.muscle,
      isCompound: cur.isCompound,
      sets: cur.sets,
      repMin: cur.repMin,
      repMax: cur.repMax,
      restSeconds: cur.restSeconds,
      targetRir: cur.targetRir,
    );
    _previous[newExerciseId] ??= await repository.getLastPerformance(
      newExerciseId,
    );
    notifyListeners();
  }

  Future<void> undoLastSet() async {
    final sets = setsFor(current.exerciseId);
    if (sets.isEmpty) return;
    final id = sets.last.id;
    if (id == null) return;
    await repository.deleteSet(id);
    await _reload();
    notifyListeners();
  }

  void goTo(int index) {
    if (exercises.isEmpty) return;
    currentIndex = index.clamp(0, exercises.length - 1);
    notifyListeners();
  }

  Future<void> finish() async {
    final id = sessionId;
    if (id != null) await repository.finishSession(id);
  }

  Future<void> discard() async {
    final id = sessionId;
    if (id != null) await repository.discardSession(id);
  }
}
