enum SyncEntityType { profile, measurement, workoutSession, foodLog, program }

enum SyncRecordStatus { localOnly, pendingUpload, synced, failed }

class CloudSyncConsent {
  const CloudSyncConsent({
    required this.enabled,
    required this.policyVersion,
    this.updatedAt,
  });

  static const currentPolicyVersion = '1.0-tr';

  final bool enabled;
  final String policyVersion;
  final DateTime? updatedAt;

  bool get hasCurrentConsent =>
      enabled && policyVersion == currentPolicyVersion;

  CloudSyncConsent copyWith({
    bool? enabled,
    String? policyVersion,
    DateTime? updatedAt,
  }) {
    return CloudSyncConsent(
      enabled: enabled ?? this.enabled,
      policyVersion: policyVersion ?? this.policyVersion,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class CloudSyncReport {
  const CloudSyncReport({
    required this.uploadedCount,
    required this.downloadedCount,
    required this.syncedAt,
    this.skippedReason,
  });

  final int uploadedCount;
  final int downloadedCount;
  final DateTime syncedAt;
  final String? skippedReason;

  bool get wasSkipped => skippedReason != null;
}

abstract class CloudSyncService {
  Future<CloudSyncReport> syncPending({
    required String userId,
    required CloudSyncConsent consent,
  });

   Future<void> deleteUserCloudData({
    required String userId,
  });
}
