import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/nutrition_target.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/nutrition/bmr_calculator.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/domain/nutrition/tdee_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

UserProfile emre({Goal goal = Goal.gainMuscle}) => UserProfile(
  sex: Sex.male,
  age: 27,
  heightCm: 178,
  weightKg: 76,
  activityLevel: ActivityLevel.moderate,
  goal: goal,
);

void main() {
  group('BMR', () {
    test('erkek, Mifflin-St Jeor', () {
      expect(calculateBmr(emre()), closeTo(1742.5, 0.01));
    });

    test('kadın, Mifflin-St Jeor', () {
      const p = UserProfile(
        sex: Sex.female,
        age: 30,
        heightCm: 165,
        weightKg: 60,
        activityLevel: ActivityLevel.light,
        goal: Goal.maintain,
      );
      expect(calculateBmr(p), closeTo(1320.25, 0.01));
    });

    test('vücut yağ oranı varsa Katch-McArdle kullanılır', () {
      const p = UserProfile(
        sex: Sex.male,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        bodyFatPct: 20,
        activityLevel: ActivityLevel.moderate,
        goal: Goal.maintain,
      );
      expect(calculateBmr(p), closeTo(1752.4, 0.01));
    });
  });

  group('TDEE', () {
    test('BMR x aktivite çarpanı', () {
      expect(calculateTdee(emre()), closeTo(2700.875, 0.01));
    });
  });

  group('Makrolar', () {
    test('kas kazanımı: %10 fazla kalori', () {
      final t = calculateNutritionTarget(emre());
      expect(t.kcal, 2971);
      expect(t.proteinG, 152);
      expect(t.fatG, 68);
      expect(t.carbsG, 438);
      expect(t.warnings, isEmpty);
    });

    test('yağ yakımı: %20 açık, daha yüksek protein', () {
      final t = calculateNutritionTarget(emre(goal: Goal.loseFat));
      expect(t.kcal, 2161);
      expect(t.proteinG, 167);
      expect(t.kcal, lessThan(t.tdee));
    });

    test('makro kalorileri toplam kaloriyle uyumlu', () {
      final t = calculateNutritionTarget(emre());
      final sum = t.proteinG * 4 + t.carbsG * 4 + t.fatG * 9;
      expect((sum - t.kcal).abs(), lessThanOrEqualTo(5));
    });
  });

  group('Güvenlik', () {
    test('kalori tabanı uygulanır ve uyarı eklenir', () {
      const p = UserProfile(
        sex: Sex.female,
        age: 40,
        heightCm: 150,
        weightKg: 45,
        activityLevel: ActivityLevel.sedentary,
        goal: Goal.loseFat,
      );
      final t = calculateNutritionTarget(p);
      expect(t.kcal, 1200);
      expect(
        t.warnings.where((w) => w == NutritionWarning.calorieFloorApplied),
        hasLength(1),
      );
    });

    test('erkek için 1500 kcal tabanı uygulanır ve uyarı tekildir', () {
      const p = UserProfile(
        sex: Sex.male,
        age: 55,
        heightCm: 170,
        weightKg: 60,
        activityLevel: ActivityLevel.sedentary,
        goal: Goal.loseFat,
      );
      final t = calculateNutritionTarget(p);
      expect(t.kcal, 1500);
      expect(
        t.warnings.where((w) => w == NutritionWarning.calorieFloorApplied),
        hasLength(1),
      );
    });

    test('kalan kalori <= 0 olduğunda karbonhidrat 0 olur ve carbsTooLow tekildir', () {
      const p = UserProfile(
        sex: Sex.male,
        age: 45,
        heightCm: 175,
        weightKg: 140,
        activityLevel: ActivityLevel.sedentary,
        goal: Goal.loseFat,
      );
      final t = calculateNutritionTarget(p);
      expect(t.carbsG, 0);
      expect(
        t.warnings.where((w) => w == NutritionWarning.carbsTooLow),
        hasLength(1),
      );
    });

    test('tüm hedeflerde makro kalorileri yuvarlama toleransı içinde', () {
      for (final goal in Goal.values) {
        final t = calculateNutritionTarget(emre(goal: goal));
        final sum = t.proteinG * 4 + t.carbsG * 4 + t.fatG * 9;
        expect((sum - t.kcal).abs(), lessThanOrEqualTo(5));
      }
    });

    test('18 yaş altına plan üretilmez', () {
      const p = UserProfile(
        sex: Sex.male,
        age: 17,
        heightCm: 175,
        weightKg: 65,
        activityLevel: ActivityLevel.moderate,
        goal: Goal.gainMuscle,
      );
      expect(
        () => calculateNutritionTarget(p),
        throwsA(isA<InvalidProfileException>()),
      );
    });

    test('zayıf (BMI < 18.5) kişiye yağ yakma hedefi verilmez', () {
      const p = UserProfile(
        sex: Sex.female,
        age: 25,
        heightCm: 170,
        weightKg: 50,
        activityLevel: ActivityLevel.light,
        goal: Goal.loseFat,
      );
      expect(
        SafetyLimits.validate(p),
        contains(ProfileIssue.fatLossNotAdvisedUnderweight),
      );
    });
  });
}
