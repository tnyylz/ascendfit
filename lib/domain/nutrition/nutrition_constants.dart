import '../models/enums.dart';

/// Ayarlanabilir başlangıç değerleri. Bir diyetisyen/antrenörle doğrulanmalı.
class NutritionConstants {
  // Hedefe göre kalori ayarı (TDEE'nin yüzdesi)
  static const double gainSurplus = 0.10;
  static const double lossDeficit = 0.20;

  // Protein (g / kg vücut ağırlığı)
  static const double proteinGain = 2.0;
  static const double proteinLoss = 2.2; // açıkta kas korumak için daha yüksek
  static const double proteinMaintain = 1.8;

  // Yağ (g / kg) ve kalorinin en az yüzde kaçı yağdan gelmeli
  static const double fatPerKg = 0.9;
  static const double fatPerKgLoss = 0.8;
  static const double minFatKcalShare = 0.20;

  // Karbonhidrat bu değerin altına düşerse uyarı verilir
  static const int carbsWarningG = 50;

  // 1 gram başına kalori
  static const int kcalPerGramProtein = 4;
  static const int kcalPerGramCarbs = 4;
  static const int kcalPerGramFat = 9;

  static double goalFactor(Goal goal) => switch (goal) {
        Goal.gainMuscle => 1 + gainSurplus,
        Goal.loseFat => 1 - lossDeficit,
        Goal.maintain => 1.0,
      };

  static double proteinPerKg(Goal goal) => switch (goal) {
        Goal.gainMuscle => proteinGain,
        Goal.loseFat => proteinLoss,
        Goal.maintain => proteinMaintain,
      };

  static double fatGramsPerKg(Goal goal) =>
      goal == Goal.loseFat ? fatPerKgLoss : fatPerKg;
}