import '../models/training_enums.dart';

/// A target physique described as data: which muscles to emphasize.
/// Placeholder values: to be refined with a coach and later moved to
/// assets/data/physiques.json.
class PhysiqueGoal {
  const PhysiqueGoal({
    required this.id,
    required this.priority,
    this.deemphasized = const {},
  });

  final String id;
  final Set<MuscleGroup> priority;
  final Set<MuscleGroup> deemphasized;
}

class PhysiqueGoals {
  static const classic = PhysiqueGoal(
    id: 'classic_physique',
    priority: {
      MuscleGroup.sideDelts,
      MuscleGroup.back,
      MuscleGroup.rearDelts,
      MuscleGroup.chest,
    },
    deemphasized: {MuscleGroup.abs, MuscleGroup.calves},
  );

  static const athletic = PhysiqueGoal(
    id: 'athletic',
    priority: {
      MuscleGroup.back,
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.glutes,
    },
  );

  static const strongMuscular = PhysiqueGoal(
    id: 'strong_muscular',
    priority: {
      MuscleGroup.chest,
      MuscleGroup.back,
      MuscleGroup.quads,
      MuscleGroup.shoulders,
    },
  );

  static const leanToned = PhysiqueGoal(
    id: 'lean_toned',
    priority: {MuscleGroup.back, MuscleGroup.sideDelts, MuscleGroup.glutes},
  );

  static const hourglass = PhysiqueGoal(
    id: 'hourglass',
    priority: {
      MuscleGroup.glutes,
      MuscleGroup.sideDelts,
      MuscleGroup.back,
      MuscleGroup.hamstrings,
    },
  );

  static const generalFitness = PhysiqueGoal(
    id: 'general_fitness',
    priority: {},
  );

  static const List<PhysiqueGoal> all = [
    classic,
    athletic,
    strongMuscular,
    leanToned,
    hourglass,
    generalFitness,
  ];

  static PhysiqueGoal? byId(String id) {
    for (final g in all) {
      if (g.id == id) return g;
    }
    return null;
  }
}
