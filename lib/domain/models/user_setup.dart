import 'enums.dart';
import 'training_enums.dart';
import 'user_profile.dart';

class TrainingPreferences {
  const TrainingPreferences({
    required this.experience,
    required this.daysPerWeek,
    required this.maxSessionMinutes,
    required this.equipment,
    required this.physiqueId,
  });

  final ExperienceLevel experience;
  final int daysPerWeek;
  final int maxSessionMinutes;
  final Set<Equipment> equipment;
  final String physiqueId;
}

class UserSetup {
  const UserSetup({required this.profile, required this.training});

  final UserProfile profile;
  final TrainingPreferences training;

  Goal get goal => profile.goal;
}
