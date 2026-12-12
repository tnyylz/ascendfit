import 'training_enums.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.primary,
    required this.equipment,
    required this.isCompound,
    this.secondary = const [],
  });

  /// Stable id. Also used as the localization key and media file name.
  final String id;
  final MuscleGroup primary;
  final List<MuscleGroup> secondary;
  final Equipment equipment;
  final bool isCompound;
}
