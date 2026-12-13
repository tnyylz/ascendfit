import 'package:ascendfit/core/graphics/silhouette.dart';

/// Display order on the physique screen (matches the design).
const List<String> physiqueOrder = [
  'athletic',
  'classic_physique',
  'strong_muscular',
  'lean_toned',
  'hourglass',
  'general_fitness',
];

SilhouetteKind silhouetteFor(String physiqueId) => switch (physiqueId) {
      'athletic' => SilhouetteKind.athletic,
      'classic_physique' => SilhouetteKind.classic,
      'strong_muscular' => SilhouetteKind.strong,
      'lean_toned' => SilhouetteKind.lean,
      'hourglass' => SilhouetteKind.hourglass,
      _ => SilhouetteKind.general,
    };
