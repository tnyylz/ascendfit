import 'package:material_ui/material_ui.dart';

/// DESIGN.md tipografisi -> Flutter TextTheme eşlemesi:
///   display        -> headlineLarge  (32/38, Bold)
///   title          -> titleLarge     (22/28, SemiBold)
///   subtitle       -> titleMedium    (18/24, Medium)
///   body-medium    -> bodyLarge      (16/24, Medium)
///   body           -> bodyMedium     (16/24, Regular)  (Text'in varsayılanı)
///   caption        -> bodySmall      (13/18, Regular)
///   label          -> labelLarge     (14/20, SemiBold)
///   caption-medium -> labelMedium    (13/18, Medium)
TextTheme buildTextTheme(Color color) {
  TextStyle s(
    double size,
    FontWeight weight,
    double lineHeight, [
    double letterSpacing = 0,
  ]) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: lineHeight / size,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  return TextTheme(
    headlineLarge: s(32, FontWeight.w700, 38, -0.5),
    titleLarge: s(22, FontWeight.w600, 28, -0.2),
    titleMedium: s(18, FontWeight.w500, 24, -0.1),
    bodyLarge: s(16, FontWeight.w500, 24),
    bodyMedium: s(16, FontWeight.w400, 24),
    bodySmall: s(13, FontWeight.w400, 18),
    labelLarge: s(14, FontWeight.w600, 20),
    labelMedium: s(13, FontWeight.w500, 18),
  );
}

/// Kalori, kilo, set/tekrar gibi sayılarda hizalı rakamlar için:
/// Text('2.800', style: Theme.of(context).textTheme.headlineLarge?.tabular)
extension TabularFigures on TextStyle {
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
