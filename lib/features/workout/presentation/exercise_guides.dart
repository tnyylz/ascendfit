/// Written guidance for an exercise. Exercises without an entry show a
/// "coming soon" note. Ids match the exercise catalog.
class ExerciseGuide {
  const ExerciseGuide({required this.steps, required this.mistakes});

  final List<String> steps;
  final List<String> mistakes;
}

const Map<String, ExerciseGuide> exerciseGuides = {
  'barbell_bench_press': ExerciseGuide(
    steps: [
      'Gözlerin barın tam altında olacak şekilde sehpaya uzan, ayaklarını yere sağlam bas.',
      'Kürek kemiklerini geriye ve aşağıya sabitleyip göğsünü hafifçe yukarı aç.',
      'Barı omuz genişliğinden biraz daha geniş kavra ve kontrollü biçimde alt göğse indir.',
      'Nefes vererek barı başlangıç pozisyonuna güçlü ama dirsekleri kilitlemeden it.',
    ],
    mistakes: [
      'Dirsekleri 90° yana açarak omuza gereksiz yük bindirmek.',
      'Barı göğüsten sektirerek ivme almaya çalışmak.',
      'Kalçayı sehpadan kaldırmak veya ayakları yerden kesmek.',
    ],
  ),
};
