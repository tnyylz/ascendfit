/// All user-visible Turkish text lives in this file.
/// Later it can be replaced by ARB based localization (gen-l10n).
class PhysiqueText {
  const PhysiqueText(this.name, this.tagline, this.chip);

  final String name;
  final String tagline;
  final String chip;
}

class AppStrings {
  AppStrings._();

  // General
  static const appName = 'AscendFit';
  static const back = 'Geri';
  static const next = 'Devam';
  static const retry = 'Tekrar dene';
  static const loading = 'Yükleniyor…';
  static const somethingWrong = 'Bir şeyler ters gitti';
  static const comingSoon = 'Bu özellik yakında eklenecek';
  static String stepOf(int step) => '$step/5';

  // Welcome
  static const welcomeTitle = 'Hedef fiziğine bilimle ulaş';
  static const welcomeSubtitle =
      'Kişisel beslenme ve antrenman planın dakikalar içinde hazır.';
  static const start = 'Başla';
  static const haveAccount = 'Zaten hesabım var';

  // Body info
  static const bodyTitle = 'Seni tanıyalım';
  static const bodySubtitle =
      'Kalori ve makro hedeflerini sana özel hesaplayalım.';
  static const male = 'Erkek';
  static const female = 'Kadın';
  static const age = 'Yaş';
  static const height = 'Boy';
  static const weight = 'Kilo';
  static const unitCm = 'cm';
  static const unitKg = 'kg';
  static const decreaseAge = 'Yaşı azalt';
  static const increaseAge = 'Yaşı artır';
  static const decreaseHeight = 'Boyu azalt';
  static const increaseHeight = 'Boyu artır';
  static const decreaseWeight = 'Kiloyu azalt';
  static const increaseWeight = 'Kiloyu artır';
  static const bodyFatLabel = 'Vücut yağ oranı (isteğe bağlı)';
  static const bodyFatHint = 'Örn. 14';
  static const bodyFatError = 'Vücut yağ oranı %3 ile %60 arasında olmalı';

  // Goal
  static const goalTitle = 'Hedefin ne?';
  static const goalSubtitle =
      'Ana amacına göre kalori fazlası veya açığı belirlenir.';
  static const goalGain = 'Kas kazan';
  static const goalGainDesc = 'Kas kütlesini artır ve güçlen';
  static const goalLose = 'Yağ yak';
  static const goalLoseDesc = 'Kasını koruyarak yağ oranını düşür';
  static const goalMaintain = 'Formu koru';
  static const goalMaintainDesc = 'Mevcut kilonu ve kondisyonunu sürdür';
  static const goalNounGain = 'Kas kazanımı';
  static const goalNounLose = 'Yağ yakımı';
  static const goalNounMaintain = 'Formu koruma';
  static const goalUnderweightWarning =
      'Mevcut kilon yağ yakma hedefi için uygun görünmüyor. '
      'Kas kazanma ya da formu koruma hedefini seçebilirsin.';

  // Physique
  static const physiqueTitle = 'Ulaşmak istediğin fizik';
  static const physiqueSubtitle =
      'Programındaki hacim ve bölge dağılımını şekillendirir.';
  static const Map<String, PhysiqueText> physique = {
    'athletic': PhysiqueText('Atletik', 'Dengeli, çevik', 'Çeviklik'),
    'classic_physique': PhysiqueText(
      'Klasik Fizik',
      'Geniş omuz, ince bel',
      'Orantı',
    ),
    'strong_muscular': PhysiqueText('Güçlü ve Kaslı', 'Hacim ve güç', 'Hacim'),
    'lean_toned': PhysiqueText('Fit ve Sıkı', 'Düşük yağ, tonlu', 'Definisyon'),
    'hourglass': PhysiqueText('Kum Saati', 'Omuz-kalça dengesi', 'Denge'),
    'general_fitness': PhysiqueText(
      'Genel Form',
      'Sağlıklı ve enerjik',
      'Enerji',
    ),
  };

  // Schedule
  static const scheduleTitle = 'Antrenman düzenin';
  static const scheduleSubtitle =
      'Haftalık bölünmeni ve egzersiz seçimini buna göre kurarız.';
  static const experienceTitle = 'Deneyim seviyen';
  static const experienceBeginner = 'Yeni başlayan';
  static const experienceIntermediate = 'Orta';
  static const experienceAdvanced = 'İleri';
  static const daysTitle = 'Haftada kaç gün?';
  static const placeTitle = 'Nerede?';
  static const placeGym = 'Spor salonu';
  static const placeHome = 'Evde';
  static const equipmentTitle = 'Ekipman';
  static const equipBarbell = 'Barbell';
  static const equipDumbbell = 'Dumbbell';
  static const equipMachine = 'Makine';
  static const equipCable = 'Kablo';
  static const equipPullUpBar = 'Barfiks';
  static const equipBodyweight = 'Vücut ağırlığı';
  static const durationTitle = 'Seans süresi';
  static String minutes(int n) => '$n dk';

  // Summary
  static const summaryTitle = 'Planın hazır';
  static String summarySubtitle(String goalNoun, String physiqueName) =>
      '$goalNoun ve $physiqueName hedefin için günlük planın:';
  static const dailyTarget = 'Günlük Hedef';
  static const weeklyProgram = 'Haftalık Program';
  static String programMeta(int days, int minutes) => '$days gün / $minutes dk';
  static String daysMeta(int days) => '$days gün';
  static const kcal = 'kcal';
  static const protein = 'Protein';
  static const carbs = 'Karbonhidrat';
  static const fat = 'Yağ';
  static const gram = 'g';
  static const disclaimer =
      'Bu öneriler genel bilgilendirme amaçlıdır. Sağlık sorunun varsa bir uzmana danış.';
  static const startPlan = 'Planı başlat';
  static const saving = 'Kaydediliyor…';
  static const saveFailed = 'Plan kaydedilemedi. Lütfen tekrar dene.';
  static const planUnavailable =
      'Girdiğin bilgilerle plan oluşturulamadı. Bilgilerini kontrol et.';

  // Warnings
  static const warnCalorieFloor =
      'Hedef kalorin güvenli alt sınırın altında kaldığı için yükseltildi.';
  static const warnCarbsLow =
      'Karbonhidrat hedefin çok düşük çıktı. Bir uzmana danışmanı öneririz.';
  static const warnVolumeReduced =
      'Seans süresine sığması için bazı setler azaltıldı.';
  static const warnNoExercise =
      'Seçtiğin ekipmanla bazı kas grupları için egzersiz bulunamadı.';
  static const warnSessionLong =
      'Seçtiğin süre bazı günler için kısa kalıyor. Süreyi artırmayı düşün.';

  // Program labels
  static const weekdaysShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];
  static const focusFullBody = 'Tüm Vücut';
  static const focusUpper = 'Üst Vücut';
  static const focusLower = 'Alt Vücut';
  static const focusPush = 'İtme';
  static const focusPull = 'Çekme';
  static const focusLegs = 'Bacak';

  // Home
  static const homeSavedPlan = 'Kayıtlı planın';
  static const themeTitle = 'Görünüm';
  static const themeLight = 'Açık';
  static const themeDark = 'Koyu';
  static const themeSystem = 'Sistem';
  static const resetDebug = 'Kurulumu sıfırla (geliştirici)';

  // Navigation
  static const navToday = 'Bugün';
  static const navWorkout = 'Antrenman';
  static const navNutrition = 'Beslenme';
  static const navProgress = 'İlerleme';
  static const navProfile = 'Profil';

  // Progress
  static String measurementCount(int n) => '$n ölçüm';
  static String daysSpan(int n) => '$n gün';
  static const firstLabel = 'İlk';
  static const lastLabel = 'Son';

  // Nutrition
  static const nutritionTitle = 'Beslenme';
  static const dayToday = 'Bugün';
  static const dayYesterday = 'Dün';
  static const dayTomorrow = 'Yarın';
  static String dayOffset(int d) => d < 0 ? '${-d} gün önce' : '$d gün sonra';
  static const remainingKcal = 'Kalan kalori';
  static const carbsShort = 'Karb.';
  static const mealBreakfast = 'Kahvaltı';
  static const mealLunch = 'Öğle';
  static const mealDinner = 'Akşam';
  static const mealSnack = 'Ara öğün';
  static const addAction = 'Ekle';
  static const emptyMeal = 'Henüz öğün eklenmedi.';
  static const deleteAction = 'Sil';
  static const foodSearchHint = 'Yemek ara';
  static const foodNotFound = 'Yemek bulunamadı';
  static const amountLabel = 'Miktar';
  static const addToMeal = 'Öğüne ekle';
  static String mealSheetTitle(String meal) => '$meal — Yemek ekle';
  // Active workout
  static String exerciseOf(int i, int n) => 'Egzersiz $i/$n';
  static const finishAction = 'Bitir';
  static const hideDemo = 'Hareketi gizle';
  static const showDemo = 'Hareketi göster';
  static const demoSoon = 'Hareket gösterimi yakında eklenecek';
  static const colSet = 'Set';
  static const colPrevious = 'Önceki';
  static const colKg = 'Kg';
  static const colReps = 'Tekrar';
  static const completeSet = 'Seti tamamla';
  static const undoSet = 'Son seti geri al';
  static String nextExerciseCard(String name) => 'Sıradaki: $name';
  static const previousExercise = 'Önceki egzersiz';
  static const suggestionFirst = 'İlk kez yapıyorsun: ağırlığı sen seç.';
  static const suggestionIncrease =
      'Geçen sefer üst sınırdaydın: ağırlık artırıldı.';
  static const suggestionAddReps = 'Aynı ağırlıkla bir tekrar fazlasını dene.';
  static const suggestionRepeat = 'Geçen seferki ağırlığı tekrar et.';
  static const suggestionReduce = 'Geçen sefer zorlandın: ağırlık düşürüldü.';
  static const decreaseKg = 'Ağırlığı azalt';
  static const increaseKg = 'Ağırlığı artır';
  static const decreaseReps = 'Tekrarı azalt';
  static const increaseReps = 'Tekrarı artır';
  static const restTitle = 'Dinlenme sayacı';
  static String setDone(int n) => 'Set $n tamam';
  static const remainingTime = 'kalan süre';
  static String nextSetHint(String kg, int reps) =>
      'Sıradaki set: $kg kg × $reps';
  static String nextExerciseHint(String name) => 'Sıradaki egzersiz: $name';
  static const minus15 = '-15 sn';
  static const plus15 = '+15 sn';
  static const skipAction = 'Atla';
  static const workoutDone = 'Antrenman tamamlandı';
  static const statDuration = 'Süre';
  static const statSets = 'Set';
  static const statVolume = 'Toplam hacim';
  static const closeAction = 'Kapat';
  static const exitTitle = 'Antrenmandan çıkılsın mı?';
  static const exitBody =
      'Kaydettiğin setler duruyor, daha sonra devam edebilirsin.';
  static const exitStay = 'Devam et';
  static const exitLeave = 'Çık';
  static const exitDiscard = 'Antrenmanı iptal et';
  static const loadFailed = 'Antrenman açılamadı.';

  // Exercise detail
  static const muscleChest = 'Göğüs';
  static const muscleBack = 'Sırt';
  static const muscleShoulders = 'Omuz';
  static const muscleSideDelts = 'Yan omuz';
  static const muscleRearDelts = 'Arka omuz';
  static const muscleBiceps = 'Biceps';
  static const muscleTriceps = 'Triceps';
  static const muscleQuads = 'Ön bacak';
  static const muscleHamstrings = 'Arka bacak';
  static const muscleGlutes = 'Kalça';
  static const muscleCalves = 'Kalf';
  static const muscleAbs = 'Karın';
  static String mainMuscle(String name) => 'Ana: $name';
  static const howTo = 'Nasıl yapılır';
  static const commonMistakes = 'Sık yapılan hatalar';
  static const alternatives = 'Alternatifler';
  static const lastSets = 'Geçen seferki setler';
  static const noHistory = 'Henüz kayıt yok.';
  static const noGuide = 'Bu hareket için açıklama yakında eklenecek.';
  static String setLine(int no, String kg, int reps) =>
      '$no. set: $kg kg × $reps';
  // Progress tabs
  static const noMeasurements = 'Henüz ölçü kaydı yok.';
  static const addMeasurement = 'Ölçü ekle';
  static const measurementHistory = 'Geçmiş';
  static const latestMeasurements = 'Son ölçüler';
  static const fieldWeight = 'Kilo';
  static const fieldWaist = 'Bel';
  static const fieldChest = 'Göğüs';
  static const fieldArm = 'Kol';
  static const fieldThigh = 'Uyluk';
  static const saveAction = 'Kaydet';
  static const optionalHint = 'İsteğe bağlı';
  static const invalidValue = 'Geçerli bir değer gir.';
  static const noStrengthData = 'Henüz kaydedilmiş antrenman seti yok.';
  static const strengthTitle = 'Tahmini 1TM gelişimi';
  static const oneRmNote =
      'Tahmini 1TM: tek tekrarda kaldırabileceğin yaklaşık ağırlık.';
  static const needTwoWorkouts =
      'Grafik için aynı harekette en az iki antrenman gerekir.';
  static const recordLabel = 'Rekor';
  static const lastWorkoutLabel = 'Son antrenman';
  static const changeLabel = 'Değişim';
  static const allRecords = 'Kişisel rekorlar';
  static String setText(String kg, int reps) => '$kg kg × $reps';
}
