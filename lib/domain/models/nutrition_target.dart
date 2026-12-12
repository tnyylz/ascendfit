/// UI bu enum'a göre Türkçe metni seçer (domain'de metin yok).
enum NutritionWarning {
  calorieFloorApplied, // hedef kalori güvenli tabanın altındaydı, yükseltildi
  carbsTooLow, // karbonhidrat çok düşük çıktı
}

class NutritionTarget {
  const NutritionTarget({
    required this.bmr,
    required this.tdee,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.warnings = const [],
  });

  final double bmr;
  final double tdee;
  final int kcal;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final List<NutritionWarning> warnings;
}
