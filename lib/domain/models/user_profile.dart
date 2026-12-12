import 'enums.dart';

class UserProfile {
  const UserProfile({
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.goal,
    this.bodyFatPct,
  });

  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activityLevel;
  final Goal goal;

  /// İsteğe bağlı. Verilirse daha hassas BMR formülü kullanılır.
  final double? bodyFatPct;

  double get bmi => weightKg / ((heightCm / 100) * (heightCm / 100));
}
