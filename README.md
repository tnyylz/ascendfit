<p align="center">
  <img src="assets/icon/ascendfit_logo.jpg" alt="AscendFit Logo" width="120" style="border-radius: 24px;" />
</p>

<h1 align="center">AscendFit</h1>

<p align="center">
  An <strong>offline-first</strong> Flutter fitness assistant combining personalized workout programming, macro/calorie calculation, and progress tracking.
</p>

---

## About the Project

**AscendFit** is a personal fitness and nutrition assistant that generates deterministic weekly training programs and daily nutrition targets based on the user's biometrics, training experience, available equipment, weekly schedule, session duration limits, and target physique.

The app is built with a **local-first** architecture: it works completely offline without requiring an account, while offering optional, consent-based cloud synchronization via **Firebase Authentication** and **Cloud Firestore**.

---

## Key Features

### Training & Progression
- **Deterministic Program Generator:** Automated split selection (Full Body, Upper/Lower, PPL), muscle group prioritization (`PhysiqueGoal`), equipment filtering with `bodyweight` fallback, and session-duration volume trimming.
- **RIR-Aware Double Progression:** Suggests target weights and reps for the next set based on previous performance, logged reps, and RIR (Reps in Reserve).
- **Active Workout Experience:** Automatic rest timer, in-session exercise swapping (`alternativeExercises`), persistent per-exercise notes, barbell plate calculator, unfinished session recovery, and reopening finished sessions (`reopenSession`).
- **Visual & Video Form Support:** Offline procedural vector motion animations (`ExerciseMotionDemo`) plus one-tap YouTube form search.
- **Weekly Calendar & Deload:** Weekly completed-day tracker, workout streak counter, and automatic deload recommendations after sustained high-volume blocks.

### Nutrition & Macro Tracking
- **Science-Based Calorie & Macro Targets:** Mifflin-St Jeor and Katch-McArdle BMR formulas, TDEE multipliers, sex-specific calorie floors (`1500` / `1200 kcal`), and safety validations (`SafetyLimits`).
- **Dynamic Weight Trend Evaluation:** Evaluates 7-day rolling weight averages against the user's goal and suggests calorie target recalculation when progress stalls or shifts significantly.
- **Rich Local Food Catalog:** Built-in food database (including raw vs. cooked entries), accent-insensitive Turkish search, favorite foods, quick portion pills (`0.5x`, `1x`, `1.5x`, `2x`, `100g`), custom foods, and a multi-ingredient **Recipe Builder**.
- **Daily Convenience:** Per-meal macro breakdowns, copy-from-yesterday per meal, tap-to-edit gram amounts, and daily water intake tracking.

### Data Integrity & Sync
- **Local SQLite (Drift):** Relational local storage with soft-delete (`deletedAt`) and `syncState` tracking.
- **JSON Backup & Restore:** Versioned (`schemaVersion: 1`) full database export and transactional restore with `merge` and `replace` modes.
- **Optional Cloud Sync:** Explicit consent-based Firestore sync, anonymous-to-email account linking (`linkWithCredential`), and strict per-user `firestore.rules`.

---

## Tech Stack

| Layer | Technology / Package |
| --- | --- |
| **Framework** | Flutter & Dart (`^3.14.2`) |
| **State Management** | `flutter_riverpod` |
| **Local Database** | `drift`, `drift_flutter`, `sqlite3` |
| **Cloud & Auth** | `firebase_core`, `firebase_auth`, `cloud_firestore` |
| **Local Preferences** | `shared_preferences` |
| **Utilities** | `uuid`, `url_launcher`, `material_ui` |
| **Codegen & Tooling** | `build_runner`, `drift_dev`, `flutter_lints`, `flutter_launcher_icons` |

---

## Project Structure

```text
lib/
├── core/                  # Theme, typography, localization strings, shared widgets
├── data/
│   ├── backup/            # Versioned local JSON backup & restore service
│   ├── local/             # Drift AppDatabase and table schemas
│   └── repositories/      # Repository implementations
├── domain/
│   ├── models/            # Domain models, enums, and safe enum parsing helpers
│   ├── nutrition/         # BMR, TDEE, macro calculator, weight trend evaluator, food catalog
│   ├── physique/          # Target physique profiles and muscle priorities
│   ├── repositories/      # Abstract repository interfaces
│   └── training/          # Program generator, exercise catalog, volume & progression engines
└── features/
    ├── home/              # Main tab shell and shared providers
    ├── nutrition/         # Daily nutrition, food picker, recipe builder, water tracking
    ├── onboarding/        # 5-step onboarding setup flow
    ├── profile/           # Profile, goal/plan editing, backup, and account settings
    ├── progress/          # Body measurements, estimated 1RM, and personal records (PRs)
    ├── startup/           # Startup routing gate (StartupGate)
    ├── sync/              # Firebase Auth and Firestore sync service
    ├── today/             # Daily overview screen
    └── workout/           # Program view, active workout, rest timer, exercise details
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`>= 3.x`)
- Dart SDK (`^3.14.2`)
- A configured Firebase project (`lib/firebase_options.dart` and `firestore.rules`) if using cloud sync

### Setup & Run

```bash
# 1. Install dependencies
flutter pub get

# 2. (Optional) Run Drift code generation
dart run build_runner build --delete-conflicting-outputs

# 3. Run the app
flutter run
```

### Tests & Static Analysis

```bash
# Run all unit and widget tests
flutter test

# Run static analyzer
flutter analyze
```

---

## Disclaimer

Calorie, macro, and training volume calculations in AscendFit are provided for general informational and tracking purposes only and do not substitute for medical nutrition therapy, injury diagnosis, or professional coaching/dietitian advice.
