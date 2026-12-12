import '../models/enums.dart';
import '../models/user_profile.dart';

enum ProfileIssue {
  underMinAge,
  ageTooHigh,
  heightOutOfRange,
  weightOutOfRange,
  bodyFatOutOfRange,
  fatLossNotAdvisedUnderweight,
}

class InvalidProfileException implements Exception {
  const InvalidProfileException(this.issues);
  final List<ProfileIssue> issues;

  @override
  String toString() => 'InvalidProfileException: $issues';
}

class SafetyLimits {
  static const int minAge = 18; // reşit olmayanlara plan üretmiyoruz
  static const int maxAge = 80;
  static const double minHeightCm = 120;
  static const double maxHeightCm = 230;
  static const double minWeightKg = 35;
  static const double maxWeightKg = 250;
  static const double minBodyFatPct = 3;
  static const double maxBodyFatPct = 60;

  static const int minKcalMale = 1500;
  static const int minKcalFemale = 1200;

  /// Bu BMI altındayken "yağ yak" hedefi önerilmez.
  static const double underweightBmi = 18.5;

  static int kcalFloor(Sex sex) =>
      sex == Sex.male ? minKcalMale : minKcalFemale;

  static List<ProfileIssue> validate(UserProfile p) {
    final issues = <ProfileIssue>[];

    if (p.age < minAge) issues.add(ProfileIssue.underMinAge);
    if (p.age > maxAge) issues.add(ProfileIssue.ageTooHigh);
    if (p.heightCm < minHeightCm || p.heightCm > maxHeightCm) {
      issues.add(ProfileIssue.heightOutOfRange);
    }
    if (p.weightKg < minWeightKg || p.weightKg > maxWeightKg) {
      issues.add(ProfileIssue.weightOutOfRange);
    }
    final bf = p.bodyFatPct;
    if (bf != null && (bf < minBodyFatPct || bf > maxBodyFatPct)) {
      issues.add(ProfileIssue.bodyFatOutOfRange);
    }
    if (p.goal == Goal.loseFat && p.bmi < underweightBmi) {
      issues.add(ProfileIssue.fatLossNotAdvisedUnderweight);
    }
    return issues;
  }
}
