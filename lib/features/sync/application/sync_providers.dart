import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/body_measurement.dart';
import 'package:ascendfit/domain/models/enum_parsing.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:ascendfit/domain/models/user_profile.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:ascendfit/domain/models/workout_log.dart';
import 'package:ascendfit/domain/nutrition/macro_calculator.dart';
import 'package:ascendfit/domain/nutrition/safety_limits.dart';
import 'package:ascendfit/domain/physique/physique_goal.dart';
import 'package:ascendfit/domain/training/program_generator.dart';
import 'package:ascendfit/features/sync/domain/cloud_sync_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kConsentEnabledKey = 'sync_consent_enabled_v1';
const _kConsentVersionKey = 'sync_consent_version_v1';
const _kConsentUpdatedAtKey = 'sync_consent_updated_at_v1';
const _kLastSyncedAtKey = 'sync_last_synced_at_v1';
const _kBatchChunkLimit = 400;
const _kDeletePageLimit = 200;

final firebaseInitializedProvider = Provider<bool>((ref) {
  return Firebase.apps.isNotEmpty;
});

final authStateProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseInitializedProvider)) {
    return const Stream<User?>.empty();
  }
  return FirebaseAuth.instance.authStateChanges();
});

class CloudSyncConsentNotifier extends AsyncNotifier<CloudSyncConsent> {
  @override
  Future<CloudSyncConsent> build() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kConsentEnabledKey) ?? false;
    final version = prefs.getString(_kConsentVersionKey) ?? '';
    final millis = prefs.getInt(_kConsentUpdatedAtKey);
    return CloudSyncConsent(
      enabled: enabled,
      policyVersion: version,
      updatedAt: millis != null
          ? DateTime.fromMillisecondsSinceEpoch(millis)
          : null,
    );
  }

  Future<void> setConsentEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final version = enabled ? CloudSyncConsent.currentPolicyVersion : '';
    await prefs.setBool(_kConsentEnabledKey, enabled);
    await prefs.setString(_kConsentVersionKey, version);
    await prefs.setInt(_kConsentUpdatedAtKey, now.millisecondsSinceEpoch);
    state = AsyncData(
      CloudSyncConsent(
        enabled: enabled,
        policyVersion: version,
        updatedAt: now,
      ),
    );
  }
}

final cloudSyncConsentProvider =
    AsyncNotifierProvider<CloudSyncConsentNotifier, CloudSyncConsent>(
      CloudSyncConsentNotifier.new,
    );

final lastSyncedAtProvider = FutureProvider<DateTime?>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final millis = prefs.getInt(_kLastSyncedAtKey);
  return millis != null ? DateTime.fromMillisecondsSinceEpoch(millis) : null;
});

class FirestoreCloudSyncService implements CloudSyncService {
  FirestoreCloudSyncService(this._ref);

  final Ref _ref;

  @override
  Future<CloudSyncReport> syncPending({
    required String userId,
    required CloudSyncConsent consent,
  }) async {
    final now = DateTime.now();
    if (userId.trim().isEmpty) {
      return CloudSyncReport(
        uploadedCount: 0,
        downloadedCount: 0,
        syncedAt: now,
        skippedReason: 'no_user',
      );
    }
    if (!consent.hasCurrentConsent) {
      return CloudSyncReport(
        uploadedCount: 0,
        downloadedCount: 0,
        syncedAt: now,
        skippedReason: 'consent_required',
      );
    }
    if (!_ref.read(firebaseInitializedProvider)) {
      return CloudSyncReport(
        uploadedCount: 0,
        downloadedCount: 0,
        syncedAt: now,
        skippedReason: 'firebase_not_initialized',
      );
    }

    final firestore = FirebaseFirestore.instance;
    final userDoc = firestore.collection('users').doc(userId);
    final db = _ref.read(appDatabaseProvider);

    final setup = await _ref.read(profileRepositoryProvider).getSetup();
    final pendingMeasurements = await (db.select(
      db.bodyMeasurements,
    )..where((t) => t.syncState.equals('pending'))).get();
    final pendingSessions = await (db.select(
      db.workoutSessions,
    )..where((t) => t.syncState.equals('pending'))).get();
    final pendingFoodLogs = await (db.select(
      db.foodLogEntries,
    )..where((t) => t.syncState.equals('pending'))).get();
    final pendingCustomFoods = await (db.select(
      db.customFoods,
    )..where((t) => t.syncState.equals('pending'))).get();

    var batch = firestore.batch();
    var batchOps = 0;
    var uploaded = 0;

    Future<void> queueSet(
      DocumentReference ref,
      Map<String, dynamic> data,
    ) async {
      batch.set(ref, data, SetOptions(merge: true));

      batchOps++;
      uploaded++;

      if (batchOps >= _kBatchChunkLimit) {
        await batch.commit();

        batch = firestore.batch();
        batchOps = 0;
      }
    }

    await queueSet(userDoc, {
      'updatedAt': FieldValue.serverTimestamp(),
      'consentPolicyVersion': consent.policyVersion,
      if (setup != null) ...userSetupToCloudMap(setup),
    });

    for (final m in pendingMeasurements) {
      final docId = m.id;
      await queueSet(userDoc.collection('measurements').doc(docId), {
        'measuredAt': Timestamp.fromDate(m.measuredAt),
        'weightKg': m.weightKg,
        'bodyFatPct': m.bodyFatPct,
        'waistCm': m.waistCm,
        'chestCm': m.chestCm,
        'armCm': m.armCm,
        'thighCm': m.thighCm,
        'deletedAt': m.deletedAt != null
            ? Timestamp.fromDate(m.deletedAt!)
            : null,
      });
    }

    for (final s in pendingSessions) {
      final setRows = await (db.select(
        db.workoutSets,
      )..where((t) => t.sessionId.equals(s.id) & t.deletedAt.isNull())).get();
      final sets = [
        for (final r in setRows)
          LoggedSet(
            id: r.id,
            exerciseId: r.exerciseId,
            setNo: r.setNo,
            weightKg: r.weightKg,
            reps: r.reps,
            rir: r.rir,
            completedAt: r.completedAt,
          ),
      ];
      final volumeKg = sets.fold<double>(
        0,
        (total, item) => total + item.weightKg * item.reps,
      );
      int? dayIndex;
      if (s.programDayId != null) {
        final dayRow = await (db.select(
          db.programDays,
        )..where((t) => t.id.equals(s.programDayId!))).getSingleOrNull();
        dayIndex = dayRow?.dayIndex;
      }
      await queueSet(userDoc.collection('workouts').doc(s.id), {
        'startedAt': Timestamp.fromDate(s.startedAt),
        'endedAt': s.endedAt != null ? Timestamp.fromDate(s.endedAt!) : null,
        'dayIndex': dayIndex,
        'volumeKg': volumeKg,
        'setsCount': sets.length,
        'sets': workoutSetsToCloudList(sets),
        'deletedAt': s.deletedAt != null
            ? Timestamp.fromDate(s.deletedAt!)
            : null,
      });
    }

    for (final f in pendingFoodLogs) {
      await queueSet(
        userDoc.collection('foodLogs').doc(f.id),
        foodLogToCloudMap(f),
      );
    }

    for (final c in pendingCustomFoods) {
      await queueSet(
        userDoc.collection('customFoods').doc(c.id),
        customFoodToCloudMap(c),
      );
    }

    if (batchOps > 0) {
      await batch.commit();
    }

    await db.transaction(() async {
      await (db.update(db.profiles)..where((t) => t.syncState.equals('pending')))
          .write(const ProfilesCompanion(syncState: Value('synced')));
      if (pendingMeasurements.isNotEmpty) {
        final ids = [for (final m in pendingMeasurements) m.id];
        await (db.update(db.bodyMeasurements)..where((t) => t.id.isIn(ids)))
            .write(const BodyMeasurementsCompanion(syncState: Value('synced')));
      }
      if (pendingSessions.isNotEmpty) {
        final ids = [for (final s in pendingSessions) s.id];
        await (db.update(db.workoutSessions)..where((t) => t.id.isIn(ids)))
            .write(const WorkoutSessionsCompanion(syncState: Value('synced')));
      }
      if (pendingFoodLogs.isNotEmpty) {
        final ids = [for (final f in pendingFoodLogs) f.id];
        await (db.update(db.foodLogEntries)..where((t) => t.id.isIn(ids)))
            .write(const FoodLogEntriesCompanion(syncState: Value('synced')));
      }
      if (pendingCustomFoods.isNotEmpty) {
        final ids = [for (final c in pendingCustomFoods) c.id];
        await (db.update(db.customFoods)..where((t) => t.id.isIn(ids)))
            .write(const CustomFoodsCompanion(syncState: Value('synced')));
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastSyncedAtKey, now.millisecondsSinceEpoch);
    _ref.invalidate(lastSyncedAtProvider);

    return CloudSyncReport(
      uploadedCount: uploaded,
      downloadedCount: 0,
      syncedAt: now,
    );
  }

  Future<bool> restoreFromCloud({required String userId}) async {
    if (userId.trim().isEmpty || !_ref.read(firebaseInitializedProvider)) {
      return false;
    }

    final userDoc = FirebaseFirestore.instance.collection('users').doc(userId);
    final doc = await userDoc.get();
    final data = doc.data();
    if (data == null) return false;

    final setup = userSetupFromCloudMap(data);
    if (setup == null) return false;

    await _ref.read(profileRepositoryProvider).saveSetup(setup);

    // Ensure nutrition target and training program exist locally after restore.
    final nutritionRepo = _ref.read(nutritionRepositoryProvider);
    if (await nutritionRepo.getLatestTarget() == null) {
      try {
        await nutritionRepo.saveTarget(calculateNutritionTarget(setup.profile));
      } on InvalidProfileException {
        // Keep restored profile even if safety limits prevent auto-target.
      }
    }

    final programRepo = _ref.read(programRepositoryProvider);
    if (await programRepo.getActiveProgram() == null) {
      final physique =
          PhysiqueGoals.byId(setup.training.physiqueId) ??
          PhysiqueGoals.generalFitness;
      final program = generateProgram(
        daysPerWeek: setup.training.daysPerWeek,
        experience: setup.training.experience,
        physique: physique,
        equipment: setup.training.equipment,
        maxSessionMinutes: setup.training.maxSessionMinutes,
      );
      await programRepo.saveActiveProgram(
        program,
        name: setup.training.physiqueId,
      );
    }

    final measurementRepo = _ref.read(measurementRepositoryProvider);
    if ((await measurementRepo.getAll()).isEmpty) {
      final snap = await userDoc
          .collection('measurements')
          .orderBy('measuredAt')
          .limit(100)
          .get();
      for (final mDoc in snap.docs) {
        final m = mDoc.data();
        if (m['deletedAt'] != null) continue;
        final measuredAtRaw = m['measuredAt'];
        final weightKg = (m['weightKg'] as num?)?.toDouble();
        if (measuredAtRaw is! Timestamp || weightKg == null) continue;
        await measurementRepo.add(
          BodyMeasurement(
            measuredAt: measuredAtRaw.toDate(),
            weightKg: weightKg,
            bodyFatPct: (m['bodyFatPct'] as num?)?.toDouble(),
            waistCm: (m['waistCm'] as num?)?.toDouble(),
            chestCm: (m['chestCm'] as num?)?.toDouble(),
            armCm: (m['armCm'] as num?)?.toDouble(),
            thighCm: (m['thighCm'] as num?)?.toDouble(),
          ),
        );
      }
    }

    final db = _ref.read(appDatabaseProvider);
    final existingCustom = await _ref.read(customFoodRepositoryProvider).getAll();
    if (existingCustom.isEmpty) {
      final snap = await userDoc.collection('customFoods').limit(200).get();
      for (final cDoc in snap.docs) {
        final row = customFoodFromCloudMap(cDoc.id, cDoc.data());
        if (row != null) {
          await db.into(db.customFoods).insertOnConflictUpdate(row);
        }
      }
    }

    final existingFoodCount = await (db.select(
      db.foodLogEntries,
    )..limit(1)).get();
    if (existingFoodCount.isEmpty) {
      final snap = await userDoc.collection('foodLogs').limit(200).get();
      for (final fDoc in snap.docs) {
        final row = foodLogFromCloudMap(fDoc.id, fDoc.data());
        if (row != null) {
          await db.into(db.foodLogEntries).insertOnConflictUpdate(row);
        }
      }
    }

    final existingWorkouts = await (db.select(
      db.workoutSessions,
    )..limit(1)).get();
    if (existingWorkouts.isEmpty) {
      final activeProg = await (db.select(
        db.programs,
      )..where((t) => t.isActive.equals(true) & t.deletedAt.isNull())).getSingleOrNull();
      final dayIdByIndex = <int, String>{};
      if (activeProg != null) {
        final dayRows = await (db.select(
          db.programDays,
        )..where((t) => t.programId.equals(activeProg.id) & t.deletedAt.isNull())).get();
        for (final d in dayRows) {
          dayIdByIndex[d.dayIndex] = d.id;
        }
      }
      final snap = await userDoc.collection('workouts').limit(100).get();
      await db.transaction(() async {
        for (final wDoc in snap.docs) {
          final data = wDoc.data();
          final dayIndex = (data['dayIndex'] as num?)?.toInt();
          final restored = workoutSessionFromCloudMap(
            wDoc.id,
            data,
            programDayId: dayIndex != null ? dayIdByIndex[dayIndex] : null,
          );
          if (restored == null) continue;
          await db
              .into(db.workoutSessions)
              .insertOnConflictUpdate(restored.session);
          for (final setRow in restored.sets) {
            await db.into(db.workoutSets).insertOnConflictUpdate(setRow);
          }
        }
      });
    }

    return true;
  }

  @override
  Future<void> deleteUserCloudData({required String userId}) async {
    if (userId.trim().isEmpty || !_ref.read(firebaseInitializedProvider)) {
      return;
    }
    final firestore = FirebaseFirestore.instance;
    final userDoc = firestore.collection('users').doc(userId);

    for (final sub in const [
      'measurements',
      'workouts',
      'foodLogs',
      'customFoods',
    ]) {
      while (true) {
        final snap = await userDoc
            .collection(sub)
            .limit(_kDeletePageLimit)
            .get();
        if (snap.docs.isEmpty) break;
        final batch = firestore.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    await userDoc.delete();
  }
}

final firestoreCloudSyncServiceProvider = Provider<FirestoreCloudSyncService>((
  ref,
) {
  return FirestoreCloudSyncService(ref);
});

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return ref.watch(firestoreCloudSyncServiceProvider);
});

/// Serializes [UserSetup] for Firestore storage.
Map<String, dynamic> userSetupToCloudMap(UserSetup setup) {
  final p = setup.profile;
  final t = setup.training;
  return {
    'profile': {
      'sex': p.sex.name,
      'age': p.age,
      'heightCm': p.heightCm,
      'weightKg': p.weightKg,
      'bodyFatPct': p.bodyFatPct,
      'activityLevel': p.activityLevel.name,
      'goal': p.goal.name,
    },
    'training': {
      'experience': t.experience.name,
      'daysPerWeek': t.daysPerWeek,
      'maxSessionMinutes': t.maxSessionMinutes,
      'equipment': [for (final e in t.equipment) e.name],
      'physiqueId': t.physiqueId,
    },
  };
}

/// Restores [UserSetup] from a Firestore user document map, using safe enum
/// parsing and sensible fallbacks for older cloud records.
UserSetup? userSetupFromCloudMap(Map<String, dynamic> data) {
  final profileMap = data['profile'];
  if (profileMap is! Map<String, dynamic>) return null;

  final trainingMap = data['training'] is Map<String, dynamic>
      ? data['training'] as Map<String, dynamic>
      : const <String, dynamic>{};

  final rawEquipment = trainingMap['equipment'] as List<dynamic>? ?? const [];
  final equipment = rawEquipment
      .whereType<String>()
      .map((name) => tryEnumByName(Equipment.values, name))
      .whereType<Equipment>()
      .toSet();

  final daysRaw = (trainingMap['daysPerWeek'] as num?)?.toInt() ?? 4;
  final days = daysRaw.clamp(2, 6);
  final minutesRaw = (trainingMap['maxSessionMinutes'] as num?)?.toInt() ?? 60;
  final minutes = minutesRaw < 30 ? 30 : minutesRaw;

  return UserSetup(
    profile: UserProfile(
      sex: enumByNameOrDefault(
        Sex.values,
        profileMap['sex'] as String?,
        Sex.male,
      ),
      age: ((profileMap['age'] as num?)?.toInt() ?? 23).clamp(
        SafetyLimits.minAge,
        SafetyLimits.maxAge,
      ),
      heightCm: (profileMap['heightCm'] as num?)?.toDouble() ?? 175,
      weightKg: (profileMap['weightKg'] as num?)?.toDouble() ?? 75,
      bodyFatPct: (profileMap['bodyFatPct'] as num?)?.toDouble(),
      activityLevel: enumByNameOrDefault(
        ActivityLevel.values,
        profileMap['activityLevel'] as String?,
        ActivityLevel.moderate,
      ),
      goal: enumByNameOrDefault(
        Goal.values,
        profileMap['goal'] as String?,
        Goal.gainMuscle,
      ),
    ),
    training: TrainingPreferences(
      experience: enumByNameOrDefault(
        ExperienceLevel.values,
        trainingMap['experience'] as String?,
        ExperienceLevel.beginner,
      ),
      daysPerWeek: days,
      maxSessionMinutes: minutes,
      equipment: equipment,
      physiqueId: (trainingMap['physiqueId'] as String?) ?? 'athletic',
    ),
  );
}

/// Formats a calendar date as timezone-independent `yyyy-MM-dd`.
String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses a `yyyy-MM-dd` date key into a local midnight [DateTime], or null.
DateTime? parseDateKey(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  return DateTime(y, m, d);
}

List<Map<String, dynamic>> workoutSetsToCloudList(List<LoggedSet> sets) => [
  for (final s in sets)
    {
      'id': s.id,
      'exerciseId': s.exerciseId,
      'setNo': s.setNo,
      'weightKg': s.weightKg,
      'reps': s.reps,
      'rir': s.rir,
      'completedAt': s.completedAt.toUtc().toIso8601String(),
    },
];

List<LoggedSet> workoutSetsFromCloudList(List<dynamic> raw) {
  final result = <LoggedSet>[];
  for (final item in raw) {
    if (item is! Map<String, dynamic>) continue;
    final exerciseId = item['exerciseId'] as String?;
    final setNo = (item['setNo'] as num?)?.toInt();
    final weightKg = (item['weightKg'] as num?)?.toDouble();
    final reps = (item['reps'] as num?)?.toInt();
    final completedRaw = item['completedAt'] as String?;
    final completedAt = completedRaw == null
        ? null
        : DateTime.tryParse(completedRaw);
    if (exerciseId == null ||
        setNo == null ||
        weightKg == null ||
        reps == null ||
        completedAt == null) {
      continue;
    }
    result.add(
      LoggedSet(
        id: item['id'] as String?,
        exerciseId: exerciseId,
        setNo: setNo,
        weightKg: weightKg,
        reps: reps,
        rir: (item['rir'] as num?)?.toInt(),
        completedAt: completedAt,
      ),
    );
  }
  return result;
}

Map<String, dynamic> foodLogToCloudMap(FoodLogRow f) => {
  'loggedOnDate': formatDateKey(f.loggedOn),
  'meal': f.meal.name,
  'foodId': f.foodId,
  'name': f.name,
  'grams': f.grams,
  'kcal': f.kcal,
  'proteinG': f.proteinG,
  'carbsG': f.carbsG,
  'fatG': f.fatG,
  'createdAt': f.createdAt.toUtc().toIso8601String(),
  'updatedAt': f.updatedAt.toUtc().toIso8601String(),
  'deletedAt': f.deletedAt?.toUtc().toIso8601String(),
};

FoodLogEntriesCompanion? foodLogFromCloudMap(
  String id,
  Map<String, dynamic> data,
) {
  if (data['deletedAt'] != null) return null;
  final loggedOn = parseDateKey(data['loggedOnDate'] as String?);
  final name = data['name'] as String?;
  final grams = (data['grams'] as num?)?.toDouble();
  final kcal = (data['kcal'] as num?)?.toDouble();
  final proteinG = (data['proteinG'] as num?)?.toDouble();
  final carbsG = (data['carbsG'] as num?)?.toDouble();
  final fatG = (data['fatG'] as num?)?.toDouble();
  if (loggedOn == null ||
      name == null ||
      grams == null ||
      kcal == null ||
      proteinG == null ||
      carbsG == null ||
      fatG == null) {
    return null;
  }
  final created =
      DateTime.tryParse(data['createdAt'] as String? ?? '') ?? DateTime.now();
  final updated =
      DateTime.tryParse(data['updatedAt'] as String? ?? '') ?? created;

  return FoodLogEntriesCompanion.insert(
    id: id,
    loggedOn: loggedOn,
    meal: enumByNameOrDefault(
      MealType.values,
      data['meal'] as String?,
      MealType.lunch,
    ),
    foodId: Value(data['foodId'] as String?),
    name: name,
    grams: grams,
    kcal: kcal,
    proteinG: proteinG,
    carbsG: carbsG,
    fatG: fatG,
    createdAt: created,
    updatedAt: updated,
    syncState: const Value('synced'),
  );
}

Map<String, dynamic> customFoodToCloudMap(CustomFoodRow c) => {
  'name': c.name,
  'kcal100': c.kcal100,
  'protein100': c.protein100,
  'carbs100': c.carbs100,
  'fat100': c.fat100,
  'servingLabel': c.servingLabel,
  'servingGrams': c.servingGrams,
  'createdAt': c.createdAt.toUtc().toIso8601String(),
  'updatedAt': c.updatedAt.toUtc().toIso8601String(),
  'deletedAt': c.deletedAt?.toUtc().toIso8601String(),
};

CustomFoodsCompanion? customFoodFromCloudMap(
  String id,
  Map<String, dynamic> data,
) {
  if (data['deletedAt'] != null) return null;
  final name = data['name'] as String?;
  final kcal100 = (data['kcal100'] as num?)?.toDouble();
  final protein100 = (data['protein100'] as num?)?.toDouble();
  final carbs100 = (data['carbs100'] as num?)?.toDouble();
  final fat100 = (data['fat100'] as num?)?.toDouble();
  if (name == null ||
      kcal100 == null ||
      protein100 == null ||
      carbs100 == null ||
      fat100 == null) {
    return null;
  }
  final created =
      DateTime.tryParse(data['createdAt'] as String? ?? '') ?? DateTime.now();
  final updated =
      DateTime.tryParse(data['updatedAt'] as String? ?? '') ?? created;

  return CustomFoodsCompanion.insert(
    id: id,
    name: name,
    kcal100: kcal100,
    protein100: protein100,
    carbs100: carbs100,
    fat100: fat100,
    servingLabel: (data['servingLabel'] as String?) ?? '100 g',
    servingGrams: (data['servingGrams'] as num?)?.toDouble() ?? 100.0,
    createdAt: created,
    updatedAt: updated,
    syncState: const Value('synced'),
  );
}

DateTime? _parseCloudDateTime(Object? raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is String) return DateTime.tryParse(raw);
  return null;
}

({WorkoutSessionsCompanion session, List<WorkoutSetsCompanion> sets})?
workoutSessionFromCloudMap(
  String id,
  Map<String, dynamic> data, {
  String? programDayId,
}) {
  if (data['deletedAt'] != null) return null;
  final startedAt = _parseCloudDateTime(data['startedAt']);
  if (startedAt == null) return null;
  final endedAt = _parseCloudDateTime(data['endedAt']);
  final now = DateTime.now();

  final rawSets = data['sets'] as List<dynamic>? ?? const [];
  final parsedSets = workoutSetsFromCloudList(rawSets);
  final sets = <WorkoutSetsCompanion>[
    for (final s in parsedSets)
      WorkoutSetsCompanion.insert(
        id: (s.id != null && s.id!.isNotEmpty)
            ? s.id!
            : '${id}_${s.exerciseId}_${s.setNo}',
        sessionId: id,
        exerciseId: s.exerciseId,
        setNo: s.setNo,
        weightKg: s.weightKg,
        reps: s.reps,
        rir: Value(s.rir),
        completedAt: s.completedAt,
        createdAt: s.completedAt,
        updatedAt: s.completedAt,
        syncState: const Value('synced'),
      ),
  ];

  final session = WorkoutSessionsCompanion.insert(
    id: id,
    programDayId: Value(programDayId),
    startedAt: startedAt,
    endedAt: Value(endedAt),
    createdAt: startedAt,
    updatedAt: endedAt ?? now,
    syncState: const Value('synced'),
  );
  return (session: session, sets: sets);
}
