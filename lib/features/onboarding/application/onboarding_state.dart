import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';

enum TrainingPlace { gym, home }

/// Everything the user enters during onboarding. Defaults match the design mock.
class OnboardingState {
  const OnboardingState({
    this.sex = Sex.male,
    this.age = 27,
    this.heightCm = 178,
    this.weightKg = 76,
    this.bodyFatPct,
    this.goal = Goal.gainMuscle,
    this.physiqueId = 'classic_physique',
    this.experience = ExperienceLevel.intermediate,
    this.daysPerWeek = 4,
    this.place = TrainingPlace.gym,
    this.equipment = gymEquipment,
    this.sessionMinutes = 60,
  });

  static const Set<Equipment> gymEquipment = {
    Equipment.barbell,
    Equipment.dumbbell,
    Equipment.machine,
    Equipment.cable,
  };
  static const Set<Equipment> homeEquipment = {Equipment.dumbbell};

  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final double? bodyFatPct;
  final Goal goal;
  final String physiqueId;
  final ExperienceLevel experience;
  final int daysPerWeek;
  final TrainingPlace place;
  final Set<Equipment> equipment;
  final int sessionMinutes;

  /// The design does not ask about daily activity, so it is derived from how
  /// many days the user trains.
  ActivityLevel get activityLevel => switch (daysPerWeek) {
        <= 3 => ActivityLevel.light,
        <= 5 => ActivityLevel.moderate,
        _ => ActivityLevel.active,
      };

  UserProfile get profile => UserProfile(
        sex: sex,
        age: age,
        heightCm: heightCm,
        weightKg: weightKg,
        bodyFatPct: bodyFatPct,
        activityLevel: activityLevel,
        goal: goal,
      );

  TrainingPreferences get training => TrainingPreferences(
        experience: experience,
        daysPerWeek: daysPerWeek,
        maxSessionMinutes: sessionMinutes,
        equipment: equipment,
        physiqueId: physiqueId,
      );

  UserSetup get setup => UserSetup(profile: profile, training: training);

  bool get bodyFatValid {
    final bf = bodyFatPct;
    if (bf == null) return true;
    return bf >= SafetyLimits.minBodyFatPct && bf <= SafetyLimits.maxBodyFatPct;
  }

  bool get bodyInfoValid => bodyFatValid;

  /// Fat loss is not offered to underweight users.
  bool get goalBlocked =>
      goal == Goal.loseFat && profile.bmi < SafetyLimits.underweightBmi;

  OnboardingState copyWith({
    Sex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    double? bodyFatPct,
    bool clearBodyFat = false,
    Goal? goal,
    String? physiqueId,
    ExperienceLevel? experience,
    int? daysPerWeek,
    TrainingPlace? place,
    Set<Equipment>? equipment,
    int? sessionMinutes,
  }) {
    return OnboardingState(
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      bodyFatPct: clearBodyFat ? null : (bodyFatPct ?? this.bodyFatPct),
      goal: goal ?? this.goal,
      physiqueId: physiqueId ?? this.physiqueId,
      experience: experience ?? this.experience,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      place: place ?? this.place,
      equipment: equipment ?? this.equipment,
      sessionMinutes: sessionMinutes ?? this.sessionMinutes,
    );
  }
}
