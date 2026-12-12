import '../models/user_profile.dart';
import 'bmr_calculator.dart';

/// Günlük toplam enerji harcaması (kcal/gün).
double calculateTdee(UserProfile p) =>
    calculateBmr(p) * p.activityLevel.multiplier;
