import '../models/enums.dart';
import '../models/user_profile.dart';

/// Bazal metabolizma hızı (kcal/gün).
/// Vücut yağ oranı varsa Katch-McArdle, yoksa Mifflin-St Jeor kullanılır.
double calculateBmr(UserProfile p) {
  final bf = p.bodyFatPct;
  if (bf != null) {
    final leanMassKg = p.weightKg * (1 - bf / 100);
    return 370 + 21.6 * leanMassKg;
  }
  final base = 10 * p.weightKg + 6.25 * p.heightCm - 5 * p.age;
  return p.sex == Sex.male ? base + 5 : base - 161;
}
