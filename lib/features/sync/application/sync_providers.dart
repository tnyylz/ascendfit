import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/features/sync/domain/cloud_sync_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kConsentEnabledKey = 'sync_consent_enabled_v1';
const _kConsentVersionKey = 'sync_consent_version_v1';
const _kConsentUpdatedAtKey = 'sync_consent_updated_at_v1';
const _kLastSyncedAtKey = 'sync_last_synced_at_v1';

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

    final setup = await _ref.read(profileRepositoryProvider).getSetup();
    final profile = setup?.profile;
    final measurements = await _ref
        .read(measurementRepositoryProvider)
        .getAll();
    final sessions = await _ref
        .read(workoutRepositoryProvider)
        .getRecentSessions(limit: 100);

    final batch = firestore.batch();
    var uploaded = 0;

    batch.set(userDoc, {
      'updatedAt': FieldValue.serverTimestamp(),
      'consentPolicyVersion': consent.policyVersion,
      'profile': profile != null
          ? {
              'goal': profile.goal.name,
              'sex': profile.sex.name,
              'heightCm': profile.heightCm,
              'weightKg': profile.weightKg,
              'activityLevel': profile.activityLevel.name,
            }
          : null,
    }, SetOptions(merge: true));
    uploaded += 1;

    final recentMeasurements = measurements.length > 50
        ? measurements.sublist(measurements.length - 50)
        : measurements;
    for (var i = 0; i < recentMeasurements.length; i++) {
      final m = recentMeasurements[i];
      final docId = '${m.measuredAt.millisecondsSinceEpoch}_$i';
      batch.set(userDoc.collection('measurements').doc(docId), {
        'measuredAt': Timestamp.fromDate(m.measuredAt),
        'weightKg': m.weightKg,
        'waistCm': m.waistCm,
        'chestCm': m.chestCm,
        'armCm': m.armCm,
        'thighCm': m.thighCm,
      }, SetOptions(merge: true));
      uploaded += 1;
    }

    for (final s in sessions) {
      batch.set(userDoc.collection('workouts').doc(s.id), {
        'startedAt': Timestamp.fromDate(s.startedAt),
        'endedAt': s.endedAt != null ? Timestamp.fromDate(s.endedAt!) : null,
        'dayIndex': s.dayIndex,
        'volumeKg': s.volumeKg,
        'setsCount': s.sets.length,
      }, SetOptions(merge: true));
      uploaded += 1;
    }

    await batch.commit();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastSyncedAtKey, now.millisecondsSinceEpoch);
    _ref.invalidate(lastSyncedAtProvider);

    return CloudSyncReport(
      uploadedCount: uploaded,
      downloadedCount: 0,
      syncedAt: now,
    );
  }

  @override
  Future<void> deleteUserCloudData({required String userId}) async {
    if (userId.trim().isEmpty || !_ref.read(firebaseInitializedProvider)) {
      return;
    }
    final firestore = FirebaseFirestore.instance;
    final userDoc = firestore.collection('users').doc(userId);

    for (final sub in const ['measurements', 'workouts']) {
      final snap = await userDoc.collection(sub).limit(200).get();
      if (snap.docs.isEmpty) continue;
      final batch = firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await userDoc.delete();
  }
}

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return FirestoreCloudSyncService(ref);
});
