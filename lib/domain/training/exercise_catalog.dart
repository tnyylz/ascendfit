import '../models/exercise.dart';
import '../models/training_enums.dart';

/// Built-in starter catalog. Later replaced/extended by assets/data/exercises.json
/// (with media paths and license info).
class ExerciseCatalog {
  static const List<Exercise> all = [
    // Chest
    Exercise(
      id: 'barbell_bench_press',
      primary: MuscleGroup.chest,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.triceps, MuscleGroup.shoulders],
    ),
    Exercise(
      id: 'incline_dumbbell_press',
      primary: MuscleGroup.chest,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.shoulders, MuscleGroup.triceps],
    ),
    Exercise(
      id: 'machine_chest_press',
      primary: MuscleGroup.chest,
      equipment: Equipment.machine,
      isCompound: true,
      secondary: [MuscleGroup.triceps],
    ),
    Exercise(
      id: 'push_up',
      primary: MuscleGroup.chest,
      equipment: Equipment.bodyweight,
      isCompound: true,
      secondary: [MuscleGroup.triceps, MuscleGroup.shoulders],
    ),
    Exercise(
      id: 'cable_fly',
      primary: MuscleGroup.chest,
      equipment: Equipment.cable,
      isCompound: false,
    ),
    Exercise(
      id: 'dumbbell_fly',
      primary: MuscleGroup.chest,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),

    // Back
    Exercise(
      id: 'pull_up',
      primary: MuscleGroup.back,
      equipment: Equipment.pullUpBar,
      isCompound: true,
      secondary: [MuscleGroup.biceps],
    ),
    Exercise(
      id: 'lat_pulldown',
      primary: MuscleGroup.back,
      equipment: Equipment.cable,
      isCompound: true,
      secondary: [MuscleGroup.biceps],
    ),
    Exercise(
      id: 'barbell_row',
      primary: MuscleGroup.back,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.biceps, MuscleGroup.rearDelts],
    ),
    Exercise(
      id: 'seated_cable_row',
      primary: MuscleGroup.back,
      equipment: Equipment.cable,
      isCompound: true,
      secondary: [MuscleGroup.biceps, MuscleGroup.rearDelts],
    ),
    Exercise(
      id: 'dumbbell_row',
      primary: MuscleGroup.back,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.biceps],
    ),
    Exercise(
      id: 'machine_row',
      primary: MuscleGroup.back,
      equipment: Equipment.machine,
      isCompound: true,
      secondary: [MuscleGroup.biceps],
    ),

    // Shoulders (front delts / overhead pressing)
    Exercise(
      id: 'overhead_press',
      primary: MuscleGroup.shoulders,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.triceps],
    ),
    Exercise(
      id: 'dumbbell_shoulder_press',
      primary: MuscleGroup.shoulders,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.triceps],
    ),
    Exercise(
      id: 'machine_shoulder_press',
      primary: MuscleGroup.shoulders,
      equipment: Equipment.machine,
      isCompound: true,
      secondary: [MuscleGroup.triceps],
    ),
    Exercise(
      id: 'pike_push_up',
      primary: MuscleGroup.shoulders,
      equipment: Equipment.bodyweight,
      isCompound: true,
      secondary: [MuscleGroup.triceps],
    ),

    // Side delts
    Exercise(
      id: 'dumbbell_lateral_raise',
      primary: MuscleGroup.sideDelts,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),
    Exercise(
      id: 'cable_lateral_raise',
      primary: MuscleGroup.sideDelts,
      equipment: Equipment.cable,
      isCompound: false,
    ),
    Exercise(
      id: 'machine_lateral_raise',
      primary: MuscleGroup.sideDelts,
      equipment: Equipment.machine,
      isCompound: false,
    ),

    // Rear delts
    Exercise(
      id: 'rear_delt_fly',
      primary: MuscleGroup.rearDelts,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),
    Exercise(
      id: 'face_pull',
      primary: MuscleGroup.rearDelts,
      equipment: Equipment.cable,
      isCompound: false,
    ),
    Exercise(
      id: 'reverse_pec_deck',
      primary: MuscleGroup.rearDelts,
      equipment: Equipment.machine,
      isCompound: false,
    ),

    // Biceps
    Exercise(
      id: 'barbell_curl',
      primary: MuscleGroup.biceps,
      equipment: Equipment.barbell,
      isCompound: false,
    ),
    Exercise(
      id: 'dumbbell_curl',
      primary: MuscleGroup.biceps,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),
    Exercise(
      id: 'hammer_curl',
      primary: MuscleGroup.biceps,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),
    Exercise(
      id: 'cable_curl',
      primary: MuscleGroup.biceps,
      equipment: Equipment.cable,
      isCompound: false,
    ),

    // Triceps
    Exercise(
      id: 'close_grip_bench_press',
      primary: MuscleGroup.triceps,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.chest],
    ),
    Exercise(
      id: 'dips',
      primary: MuscleGroup.triceps,
      equipment: Equipment.bodyweight,
      isCompound: true,
      secondary: [MuscleGroup.chest, MuscleGroup.shoulders],
    ),
    Exercise(
      id: 'triceps_pushdown',
      primary: MuscleGroup.triceps,
      equipment: Equipment.cable,
      isCompound: false,
    ),
    Exercise(
      id: 'overhead_triceps_extension',
      primary: MuscleGroup.triceps,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),
    Exercise(
      id: 'skull_crusher',
      primary: MuscleGroup.triceps,
      equipment: Equipment.barbell,
      isCompound: false,
    ),

    // Quads
    Exercise(
      id: 'barbell_squat',
      primary: MuscleGroup.quads,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    ),
    Exercise(
      id: 'leg_press',
      primary: MuscleGroup.quads,
      equipment: Equipment.machine,
      isCompound: true,
      secondary: [MuscleGroup.glutes],
    ),
    Exercise(
      id: 'goblet_squat',
      primary: MuscleGroup.quads,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.glutes],
    ),
    Exercise(
      id: 'bulgarian_split_squat',
      primary: MuscleGroup.quads,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.glutes],
    ),
    Exercise(
      id: 'walking_lunge',
      primary: MuscleGroup.quads,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    ),
    Exercise(
      id: 'bodyweight_squat',
      primary: MuscleGroup.quads,
      equipment: Equipment.bodyweight,
      isCompound: true,
      secondary: [MuscleGroup.glutes],
    ),
    Exercise(
      id: 'leg_extension',
      primary: MuscleGroup.quads,
      equipment: Equipment.machine,
      isCompound: false,
    ),

    // Hamstrings
    Exercise(
      id: 'romanian_deadlift',
      primary: MuscleGroup.hamstrings,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.glutes, MuscleGroup.back],
    ),
    Exercise(
      id: 'dumbbell_romanian_deadlift',
      primary: MuscleGroup.hamstrings,
      equipment: Equipment.dumbbell,
      isCompound: true,
      secondary: [MuscleGroup.glutes],
    ),
    Exercise(
      id: 'lying_leg_curl',
      primary: MuscleGroup.hamstrings,
      equipment: Equipment.machine,
      isCompound: false,
    ),
    Exercise(
      id: 'seated_leg_curl',
      primary: MuscleGroup.hamstrings,
      equipment: Equipment.machine,
      isCompound: false,
    ),

    // Glutes
    Exercise(
      id: 'hip_thrust',
      primary: MuscleGroup.glutes,
      equipment: Equipment.barbell,
      isCompound: true,
      secondary: [MuscleGroup.hamstrings],
    ),
    Exercise(
      id: 'glute_bridge',
      primary: MuscleGroup.glutes,
      equipment: Equipment.bodyweight,
      isCompound: true,
      secondary: [MuscleGroup.hamstrings],
    ),
    Exercise(
      id: 'cable_kickback',
      primary: MuscleGroup.glutes,
      equipment: Equipment.cable,
      isCompound: false,
    ),

    // Calves
    Exercise(
      id: 'standing_calf_raise',
      primary: MuscleGroup.calves,
      equipment: Equipment.machine,
      isCompound: false,
    ),
    Exercise(
      id: 'seated_calf_raise',
      primary: MuscleGroup.calves,
      equipment: Equipment.machine,
      isCompound: false,
    ),
    Exercise(
      id: 'dumbbell_calf_raise',
      primary: MuscleGroup.calves,
      equipment: Equipment.dumbbell,
      isCompound: false,
    ),
    Exercise(
      id: 'bodyweight_calf_raise',
      primary: MuscleGroup.calves,
      equipment: Equipment.bodyweight,
      isCompound: false,
    ),

    // Abs
    Exercise(
      id: 'cable_crunch',
      primary: MuscleGroup.abs,
      equipment: Equipment.cable,
      isCompound: false,
    ),
    Exercise(
      id: 'hanging_leg_raise',
      primary: MuscleGroup.abs,
      equipment: Equipment.pullUpBar,
      isCompound: false,
    ),
    Exercise(
      id: 'crunch',
      primary: MuscleGroup.abs,
      equipment: Equipment.bodyweight,
      isCompound: false,
    ),
  ];

  static final Map<String, Exercise> byId = {for (final e in all) e.id: e};
}
