import 'dart:convert';

import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kExcludedExercisesKey = 'excluded_exercise_ids_v1';
const _kExerciseNotesKey = 'exercise_notes_v1';

/// Sets of an exercise from its most recent finished session.
/// Call ref.invalidate(lastPerformanceProvider) after finishing a workout.
final lastPerformanceProvider = FutureProvider.family<List<LoggedSet>, String>((
  ref,
  exerciseId,
) {
  return ref.watch(workoutRepositoryProvider).getLastPerformance(exerciseId);
});

class ExcludedExercisesNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kExcludedExercisesKey) ?? const []).toSet();
  }

  Future<void> toggle(String exerciseId) async {
    final current = {...(state.value ?? const <String>{})};
    if (!current.remove(exerciseId)) {
      current.add(exerciseId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kExcludedExercisesKey,
      current.toList()..sort(),
    );
    state = AsyncData(current);
  }
}

final excludedExercisesProvider =
    AsyncNotifierProvider<ExcludedExercisesNotifier, Set<String>>(
      ExcludedExercisesNotifier.new,
    );

class ExerciseNotesNotifier extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kExerciseNotesKey);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return {
          for (final e in decoded.entries)
            if (e.value is String && (e.value as String).trim().isNotEmpty)
              e.key: e.value as String,
        };
      }
    } catch (_) {}
    return const {};
  }

  Future<void> setNote(String exerciseId, String note) async {
    final next = {...(state.value ?? const <String, String>{})};
    final clean = note.trim();
    if (clean.isEmpty) {
      next.remove(exerciseId);
    } else {
      next[exerciseId] = clean;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kExerciseNotesKey, jsonEncode(next));
    state = AsyncData(next);
  }
}

final exerciseNotesProvider =
    AsyncNotifierProvider<ExerciseNotesNotifier, Map<String, String>>(
      ExerciseNotesNotifier.new,
    );
