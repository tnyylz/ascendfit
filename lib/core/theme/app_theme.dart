import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

const _lightBackground = Color(0xFFF6F8F7);
const _darkBackground = Color(0xFF0B0F14);

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF14724A),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFE8F3EE), // primary-tint
  onPrimaryContainer: Color(0xFF14724A),
  secondary: Color(0xFF5C7A00),
  onSecondary: Color(0xFFFFFFFF),
  error: Color(0xFFC62828),
  onError: Color(0xFFFFFFFF),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF0F1A14),
  onSurfaceVariant: Color(0xFF5B6B63), // muted
  outline: Color(0xFFE1E8E4), // border
  outlineVariant: Color(0xFFE1E8E4),
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFC6F432),
  onPrimary: Color(0xFF0B0F14),
  primaryContainer: Color(0xFF1E2B14), // primary-tint
  onPrimaryContainer: Color(0xFFC6F432),
  secondary: Color(0xFFA3C920),
  onSecondary: Color(0xFF0B0F14),
  error: Color(0xFFF87171),
  onError: Color(0xFF0B0F14),
  surface: Color(0xFF131A22),
  onSurface: Color(0xFFF4F7FA),
  onSurfaceVariant: Color(0xFF93A1B1), // muted
  outline: Color(0xFF263241), // border
  outlineVariant: Color(0xFF263241),
);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = dark ? _darkScheme : _lightScheme;

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  );
  // Design token "label": 14 / 600
  const buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
  const buttonSize = Size(0, AppSpacing.buttonHeight);

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? _darkBackground : _lightBackground,
    textTheme: buildTextTheme(scheme.onSurface),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.primary),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
      backgroundColor: scheme.surface,
      selectedColor: scheme.primaryContainer,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      indicatorShape: const StadiumBorder(),
      elevation: 0,
    ),
    extensions: [dark ? AppColors.dark : AppColors.light],
  );
}
