import 'dart:async';

import 'package:ascendfit/features/sync/application/sync_providers.dart';
import 'package:ascendfit/features/sync/domain/cloud_sync_models.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final backgroundSyncControllerProvider = Provider<BackgroundSyncController>((
  ref,
) {
  return BackgroundSyncController(ref);
});

class BackgroundSyncController {
  BackgroundSyncController(
    this._ref, {
    this.minInterval = const Duration(seconds: 15),
  });

  final Ref _ref;
  final Duration minInterval;

  DateTime? _lastAttemptAt;
  Future<CloudSyncReport?>? _inFlight;

  void triggerIfConsented({bool force = false}) {
    unawaited(syncIfConsented(force: force));
  }

  Future<CloudSyncReport?> syncIfConsented({bool force = false}) async {
    if (!force && _lastAttemptAt != null) {
      final elapsed = DateTime.now().difference(_lastAttemptAt!);
      if (elapsed < minInterval) return null;
    }

    if (_inFlight != null) {
      return _inFlight;
    }

    _inFlight = _runSync();
    try {
      return await _inFlight;
    } catch (_) {
      return null;
    } finally {
      _inFlight = null;
    }
  }

  Future<CloudSyncReport?> _runSync() async {
    final isFirebaseReady = _ref.read(firebaseInitializedProvider);
    if (!isFirebaseReady) return null;

    final consent = await _ref.read(cloudSyncConsentProvider.future);
    if (!consent.hasCurrentConsent) return null;

    _lastAttemptAt = DateTime.now();

    final auth = FirebaseAuth.instance;
    final uid =
        auth.currentUser?.uid ??
        (await auth.signInAnonymously()).user?.uid ??
        '';
    if (uid.isEmpty) return null;

    return _ref
        .read(cloudSyncServiceProvider)
        .syncPending(userId: uid, consent: consent);
  }
}
