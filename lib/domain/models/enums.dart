enum Sex { male, female }

enum Goal { gainMuscle, loseFat, maintain }

/// Aktivite çarpanları (Harris-Benedict tabanlı yaygın değerler).
enum ActivityLevel {
  sedentary(1.2), // masa başı, az hareket
  light(1.375), // haftada 1-3 gün egzersiz
  moderate(1.55), // haftada 3-5 gün egzersiz
  active(1.725), // haftada 6-7 gün egzersiz
  veryActive(1.9); // ağır fiziksel iş + antrenman

  const ActivityLevel(this.multiplier);
  final double multiplier;
}
