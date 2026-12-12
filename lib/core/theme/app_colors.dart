import 'package:material_ui/material_ui.dart';

/// Material'in karşılamadığı özel renkler.
/// Kart kenarlığı, primary-tint ve soluk metin burada değil,
/// ColorScheme içinde: outlineVariant, primaryContainer, onSurfaceVariant.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color protein;
  final Color carbs;
  final Color fat;

  static const light = AppColors(
    success: Color(0xFF15803D),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    protein: Color(0xFF1E6FD9),
    carbs: Color(0xFFD98A00),
    fat: Color(0xFFD6335C),
  );

  static const dark = AppColors(
    success: Color(0xFF34D399),
    onSuccess: Color(0xFF0B0F14),
    warning: Color(0xFFFBBF24),
    onWarning: Color(0xFF0B0F14),
    protein: Color(0xFF4DA3FF),
    carbs: Color(0xFFFFC145),
    fat: Color(0xFFFF6B8B),
  );

  @override
  AppColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? protein,
    Color? carbs,
    Color? fat,
  }) {
    return AppColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      protein: Color.lerp(protein, other.protein, t)!,
      carbs: Color.lerp(carbs, other.carbs, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
    );
  }
}

/// Kullanım: context.appColors.protein
extension AppColorsContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
