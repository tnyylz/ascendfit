import 'dart:math' as math;

import '../models/exercise.dart';
import '../models/training_enums.dart';
import '../models/workout_program.dart';
import '../physique/physique_goal.dart';
import 'exercise_catalog.dart';
import 'split_templates.dart';
import 'volume_rules.dart';

/// Builds a weekly program. Pure and deterministic: same input, same output.
WorkoutProgram generateProgram({
  required int daysPerWeek,
  required ExperienceLevel experience,
  required PhysiqueGoal physique,
  required Set<Equipment> equipment,
  required int maxSessionMinutes,
  Set<String> excludedExerciseIds = const {},
  List<Exercise> catalog = ExerciseCatalog.all,
}) {
  if (maxSessionMinutes < VolumeRules.minSessionMinutes) {
    throw ArgumentError.value(
      maxSessionMinutes,
      'maxSessionMinutes',
      'must be at least ${VolumeRules.minSessionMinutes}',
    );
  }

  final plan = buildSplitPlan(daysPerWeek);
  final available = {...equipment, Equipment.bodyweight};

  final candidates = <MuscleGroup, List<Exercise>>{
    for (final m in MuscleGroup.values)
      m: [
        for (final e in catalog)
          if (e.primary == m &&
              available.contains(e.equipment) &&
              !excludedExerciseIds.contains(e.id))
            e,
      ],
  };

  // How many days per week each muscle is trained
  final frequency = <MuscleGroup, int>{};
  for (final day in plan.days) {
    for (final m in day.muscles) {
      frequency[m] = (frequency[m] ?? 0) + 1;
    }
  }

  final warnings = <ProgramWarning>[];
  void warn(ProgramWarning w) {
    if (!warnings.contains(w)) warnings.add(w);
  }

  int rankOf(MuscleGroup m) {
    if (physique.priority.contains(m)) return 0;
    if (physique.deemphasized.contains(m)) return 2;
    return 1;
  }

  final occurrence = <MuscleGroup, int>{};
  final focusCount = <DayFocus, int>{};
  final days = <ProgramDay>[];

  for (var i = 0; i < plan.days.length; i++) {
    final template = plan.days[i];
    final variant = (focusCount[template.focus] ?? 0) + 1;
    focusCount[template.focus] = variant;

    var items = <ProgramExercise>[];

    for (final muscle in template.muscles) {
      final k = occurrence[muscle] ?? 0;
      occurrence[muscle] = k + 1;

      final pool = candidates[muscle]!;
      if (pool.isEmpty) {
        warn(ProgramWarning.noExerciseAvailable);
        continue;
      }

      final target = VolumeRules.weeklyTarget(muscle, experience, physique);
      final freq = frequency[muscle]!;
      var sets = target ~/ freq + (k < target % freq ? 1 : 0);
      sets = math.max(
        VolumeRules.minSetsPerExercise,
        math.min(sets, VolumeRules.maxSetsPerMusclePerSession),
      );

      final count = math.min(
        VolumeRules.exerciseCountForSets(sets),
        pool.length,
      );
      final picks = _pickExercises(pool, count, k);
      final base = sets ~/ picks.length;
      final extra = sets % picks.length;

      for (var j = 0; j < picks.length; j++) {
        final ex = picks[j];
        final exSets = math.min(
          VolumeRules.maxSetsPerExercise,
          base + (j < extra ? 1 : 0),
        );
        final (repMin, repMax) = VolumeRules.repRange(ex);
        items.add(
          ProgramExercise(
            exerciseId: ex.id,
            muscle: muscle,
            isCompound: ex.isCompound,
            sets: exSets,
            repMin: repMin,
            repMax: repMax,
            restSeconds: VolumeRules.restSeconds(ex),
          ),
        );
      }
    }

    items = _orderItems(items, rankOf);

    // Trim to fit the requested session length
    var trimmed = false;
    while (VolumeRules.estimateMinutes(items) > maxSessionMinutes) {
      final idx = _leastValuableIndex(items, rankOf);
      if (idx == -1) {
        warn(ProgramWarning.sessionStillTooLong);
        break;
      }
      final item = items[idx];
      if (item.sets > VolumeRules.minSetsPerExercise) {
        items[idx] = item.copyWith(sets: item.sets - 1);
      } else {
        items.removeAt(idx);
      }
      trimmed = true;
    }
    if (trimmed) warn(ProgramWarning.volumeReducedForTime);
    if (items.isNotEmpty &&
        VolumeRules.estimateMinutes(items) > maxSessionMinutes) {
      warn(ProgramWarning.sessionStillTooLong);
    }

    days.add(
      ProgramDay(
        index: i,
        focus: template.focus,
        variant: variant,
        exercises: List.unmodifiable(items),
        estimatedMinutes: VolumeRules.estimateMinutes(items),
      ),
    );
  }

  final weeklySets = <MuscleGroup, int>{};
  for (final day in days) {
    for (final e in day.exercises) {
      weeklySets[e.muscle] = (weeklySets[e.muscle] ?? 0) + e.sets;
    }
  }

  return WorkoutProgram(
    splitType: plan.type,
    days: List.unmodifiable(days),
    weeklySets: Map.unmodifiable(weeklySets),
    warnings: List.unmodifiable(warnings),
  );
}

/// Picks [count] exercises for one muscle in one session.
/// Compounds first, then isolations. [variantIndex] rotates the choice so the
/// same muscle gets different exercises on different days.
List<Exercise> _pickExercises(
  List<Exercise> pool,
  int count,
  int variantIndex,
) {
  final compounds = [
    for (final e in pool)
      if (e.isCompound) e,
  ];
  final isolations = [
    for (final e in pool)
      if (!e.isCompound) e,
  ];
  final rc = _rotate(compounds, variantIndex);
  final ri = _rotate(isolations, variantIndex);

  final compoundTarget = isolations.isEmpty ? count : (count <= 2 ? 1 : 2);

  final picked = <Exercise>[...rc.take(compoundTarget)];
  picked.addAll(ri.take(count - picked.length));

  for (final e in [...rc, ...ri]) {
    if (picked.length >= count) break;
    if (!picked.contains(e)) picked.add(e);
  }
  return picked;
}

List<T> _rotate<T>(List<T> list, int k) {
  if (list.isEmpty) return list;
  final shift = k % list.length;
  return [...list.skip(shift), ...list.take(shift)];
}

/// Compounds first, then by muscle priority, then by template order.
List<ProgramExercise> _orderItems(
  List<ProgramExercise> items,
  int Function(MuscleGroup) rankOf,
) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final ea = a.$2;
    final eb = b.$2;
    if (ea.isCompound != eb.isCompound) return ea.isCompound ? -1 : 1;
    final byRank = rankOf(ea.muscle).compareTo(rankOf(eb.muscle));
    if (byRank != 0) return byRank;
    return a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// Finds what to cut first when a session is too long.
/// Never removes the last exercise of a muscle. Returns -1 if nothing can be cut.
int _leastValuableIndex(
  List<ProgramExercise> items,
  int Function(MuscleGroup) rankOf,
) {
  var best = -1;
  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    var sameMuscle = 0;
    for (final o in items) {
      if (o.muscle == item.muscle) sameMuscle++;
    }
    final canReduce = item.sets > VolumeRules.minSetsPerExercise;
    final canRemove = sameMuscle > 1;
    if (!canReduce && !canRemove) continue;
    if (best == -1 || _isLessValuable(item, i, items[best], best, rankOf)) {
      best = i;
    }
  }
  return best;
}

bool _isLessValuable(
  ProgramExercise a,
  int aIndex,
  ProgramExercise b,
  int bIndex,
  int Function(MuscleGroup) rankOf,
) {
  final ra = rankOf(a.muscle);
  final rb = rankOf(b.muscle);
  if (ra != rb) return ra > rb; // deemphasized muscles are cut first
  if (a.isCompound != b.isCompound) return !a.isCompound; // isolation first
  if (a.sets != b.sets) return a.sets > b.sets; // cut from higher volume
  return aIndex > bIndex; // later in the session first
}

/// Returns equipment-compatible alternatives for [exerciseId] targeting the
/// same primary muscle, excluding [excludedExerciseIds] and [exerciseId].
List<Exercise> alternativeExercises({
  required String exerciseId,
  required Set<Equipment> equipment,
  Set<String> excludedExerciseIds = const {},
  List<Exercise> catalog = ExerciseCatalog.all,
}) {
  Exercise? source;
  for (final e in catalog) {
    if (e.id == exerciseId) {
      source = e;
      break;
    }
  }
  if (source == null) return const [];

  final available = {...equipment, Equipment.bodyweight};
  final matches = [
    for (final e in catalog)
      if (e.id != exerciseId &&
          e.primary == source.primary &&
          available.contains(e.equipment) &&
          !excludedExerciseIds.contains(e.id))
        e,
  ];

  matches.sort((a, b) {
    final aCompound = a.isCompound == source!.isCompound ? 0 : 1;
    final bCompound = b.isCompound == source.isCompound ? 0 : 1;
    if (aCompound != bCompound) return aCompound.compareTo(bCompound);
    final aEquip = a.equipment == source.equipment ? 0 : 1;
    final bEquip = b.equipment == source.equipment ? 0 : 1;
    return aEquip.compareTo(bEquip);
  });

  return List.unmodifiable(matches);
}
