import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/theme/theme_mode_provider.dart';
import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/onboarding/application/onboarding_controller.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:ascendfit/features/sync/application/sync_providers.dart';
import 'package:ascendfit/features/sync/domain/cloud_sync_models.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.onGoalTap});

  final VoidCallback? onGoalTap;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isSyncing = false;
  String? _statusMessage;

  String _themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => AppStrings.themeLight,
    ThemeMode.dark => AppStrings.themeDark,
    ThemeMode.system => AppStrings.themeSystem,
  };

  Future<void> _cycleTheme(WidgetRef ref, ThemeMode current) async {
    final next = switch (current) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
      ThemeMode.system => ThemeMode.light,
    };
    await ref.read(themeModeProvider.notifier).setMode(next);
  }

  Future<void> _resetData(BuildContext context, WidgetRef ref) async {
    await ref.read(appDatabaseProvider).clearAllData();
    ref.invalidate(latestTargetProvider);
    ref.invalidate(activeProgramProvider);
    ref.invalidate(onboardingControllerProvider);
    ref.invalidate(setupProvider);
    await ref.read(setupProvider.future);
    if (context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<String?> _resolveUserId(WidgetRef ref) async {
    if (!ref.read(firebaseInitializedProvider)) return null;
    final current = FirebaseAuth.instance.currentUser;
    if (current != null) return current.uid;
    final cred = await FirebaseAuth.instance.signInAnonymously();
    return cred.user?.uid;
  }

  Future<void> _syncNow(CloudSyncConsent consent) async {
    if (_isSyncing) return;
    setState(() {
      _isSyncing = true;
      _statusMessage = null;
    });
    try {
      final uid = await _resolveUserId(ref) ?? '';
      final report = await ref
          .read(cloudSyncServiceProvider)
          .syncPending(userId: uid, consent: consent);
      if (!mounted) return;
      if (report.wasSkipped) {
        final msg = switch (report.skippedReason) {
          'consent_required' =>
            'Bulut senkronu için önce açık rıza anahtarını açın.',
          'firebase_not_initialized' =>
            'Firebase oturumu bu ortamda aktif değil.',
          _ => 'Senkron atlandı (${report.skippedReason}).',
        };
        setState(() => _statusMessage = msg);
      } else {
        setState(
          () => _statusMessage =
              '${report.uploadedCount} kayıt buluta eşitlendi.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = 'Senkron hatası: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _deleteCloudData() async {
    if (_isSyncing) return;
    setState(() {
      _isSyncing = true;
      _statusMessage = null;
    });
    try {
      final uid = await _resolveUserId(ref) ?? '';
      await ref.read(cloudSyncServiceProvider).deleteUserCloudData(userId: uid);
      if (mounted) {
        setState(
          () => _statusMessage = 'Buluttaki kullanıcı verileri silindi.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = 'Silme hatası: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  void _showInfoSheet(BuildContext context, String title, String message) {
    final text = context.textStyles;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(message, style: text.bodyMedium),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final themeMode = ref.watch(themeModeProvider);
    final setup = ref.watch(setupProvider).value;
    final target = ref.watch(latestTargetProvider).value;
    final consent =
        ref.watch(cloudSyncConsentProvider).value ??
        const CloudSyncConsent(
          enabled: false,
          policyVersion: CloudSyncConsent.currentPolicyVersion,
        );
    final lastSynced = ref.watch(lastSyncedAtProvider).value;

    final profile = setup?.profile;
    final training = setup?.training;
    final Goal goal = profile?.goal ?? Goal.gainMuscle;
    final String goalTitle = goalNoun(goal);
    final String avatarInitial = goalTitle.isNotEmpty
        ? goalTitle.characters.first.toUpperCase()
        : 'A';

    final String subtitleText = training != null
        ? '${AppStrings.daysMeta(training.daysPerWeek)} • ${experienceLabel(training.experience)}'
        : AppStrings.appName;

    final String weightText = profile != null
        ? '${formatDecimal(profile.weightKg)} kg'
        : '— kg';
    final String heightText = profile != null
        ? '${formatDecimal(profile.heightCm)} cm'
        : '— cm';
    final String ageText = profile != null ? '${profile.age} yaş' : '— yaş';

    final String targetSummary = target != null
        ? '${target.kcal} kcal • ${target.proteinG} g protein'
        : '— kcal • — g protein';

    final String lastSyncText = lastSynced != null
        ? '${lastSynced.day.toString().padLeft(2, '0')}.${lastSynced.month.toString().padLeft(2, '0')} ${lastSynced.hour.toString().padLeft(2, '0')}:${lastSynced.minute.toString().padLeft(2, '0')}'
        : 'Henüz yapılmadı';

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        title: Text('Profil', style: text.titleLarge),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                _ProfileIdentityCard(
                  initial: avatarInitial,
                  title: goalTitle,
                  subtitle: subtitleText,
                  weightText: weightText,
                  heightText: heightText,
                  ageText: ageText,
                ),
                const SizedBox(height: AppSpacing.md),
                _GoalSummaryCard(
                  goalTitle: goalTitle,
                  targetSummary: targetSummary,
                  onTap:
                      widget.onGoalTap ??
                      () => _showInfoSheet(
                        context,
                        'Hedefim',
                        '$goalTitle — $targetSummary',
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                _CloudSyncCard(
                  consentEnabled: consent.hasCurrentConsent,
                  isBusy: _isSyncing,
                  lastSyncText: lastSyncText,
                  statusMessage: _statusMessage,
                  onToggleConsent: (value) async {
                    await ref
                        .read(cloudSyncConsentProvider.notifier)
                        .setConsentEnabled(value);
                  },
                  onSyncNow: () => _syncNow(consent),
                  onDeleteCloud: _deleteCloudData,
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingsCard(
                  themeLabel: _themeLabel(themeMode),
                  onThemeTap: () => _cycleTheme(ref, themeMode),
                  onUnitsTap: () => _showInfoSheet(
                    context,
                    'Birimler',
                    'Aktif birimler: kg, cm, kcal.',
                  ),
                  onNotificationsTap: () => _showInfoSheet(
                    context,
                    'Bildirimler',
                    'Hatırlatıcı ayarları yakında eklenecek.',
                  ),
                  onDataTap: () => _showInfoSheet(
                    context,
                    'Verilerim',
                    'Tüm profil, program ve beslenme verileri önce cihazda yerel olarak saklanır; açık rıza ile buluta eşitlenir.',
                  ),
                  onLicensesTap: () => showLicensePage(
                    context: context,
                    applicationName: AppStrings.appName,
                  ),
                  onLogoutTap: kDebugMode
                      ? () => _resetData(context, ref)
                      : () => _showInfoSheet(
                          context,
                          'Çıkış yap',
                          'Yerel oturum sıfırlama yalnızca geliştirme modunda aktiftir.',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CloudSyncCard extends StatelessWidget {
  const _CloudSyncCard({
    required this.consentEnabled,
    required this.isBusy,
    required this.lastSyncText,
    required this.statusMessage,
    required this.onToggleConsent,
    required this.onSyncNow,
    required this.onDeleteCloud,
  });

  final bool consentEnabled;
  final bool isBusy;
  final String lastSyncText;
  final String? statusMessage;
  final ValueChanged<bool> onToggleConsent;
  final VoidCallback onSyncNow;
  final VoidCallback onDeleteCloud;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.screen),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bulut Yedekleme', style: text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Son senkron: $lastSyncText',
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: consentEnabled,
                onChanged: isBusy ? null : onToggleConsent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Sağlık, ölçü ve antrenman verilerinin Firestore üzerinde saklanması için açık rıza gerekir. Yerel kullanım her zaman kesintisiz çalışır.',
            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          if (statusMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              statusMessage!,
              style: text.bodySmall?.copyWith(color: colors.primary),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isBusy ? null : onSyncNow,
                  child: Text(isBusy ? 'İşleniyor...' : 'Şimdi Senkronla'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton(
                onPressed: isBusy ? null : onDeleteCloud,
                child: Text(
                  'Bulut Verisini Sil',
                  style: text.labelLarge?.copyWith(color: colors.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileIdentityCard extends StatelessWidget {
  const _ProfileIdentityCard({
    required this.initial,
    required this.title,
    required this.subtitle,
    required this.weightText,
    required this.heightText,
    required this.ageText,
  });

  final String initial;
  final String title;
  final String subtitle;
  final String weightText;
  final String heightText;
  final String ageText;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.screen),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: text.titleLarge?.copyWith(color: colors.onPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: colors.outlineVariant),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _StatColumn(value: weightText, label: 'Kilo'),
              ),
              Expanded(
                child: _StatColumn(value: heightText, label: 'Boy'),
              ),
              Expanded(
                child: _StatColumn(value: ageText, label: 'Yaş'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Column(
      children: [
        Text(value, style: text.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _GoalSummaryCard extends StatelessWidget {
  const _GoalSummaryCard({
    required this.goalTitle,
    required this.targetSummary,
    required this.onTap,
  });

  final String goalTitle;
  final String targetSummary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hedefim',
                      style: text.bodySmall?.copyWith(color: colors.primary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(goalTitle, style: text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      targetSummary,
                      style: text.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.themeLabel,
    required this.onThemeTap,
    required this.onUnitsTap,
    required this.onNotificationsTap,
    required this.onDataTap,
    required this.onLicensesTap,
    required this.onLogoutTap,
  });

  final String themeLabel;
  final VoidCallback onThemeTap;
  final VoidCallback onUnitsTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onDataTap;
  final VoidCallback onLicensesTap;
  final VoidCallback onLogoutTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          _SettingsTile(
            icon: Icons.palette_outlined,
            title: 'Tema',
            trailingText: themeLabel,
            onTap: onThemeTap,
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _SettingsTile(
            icon: Icons.straighten_outlined,
            title: 'Birimler',
            trailingText: 'kg, cm',
            onTap: onUnitsTap,
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _SettingsTile(
            icon: Icons.notifications_outlined,
            title: 'Bildirimler',
            trailingText: 'Açık',
            onTap: onNotificationsTap,
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _SettingsTile(
            icon: Icons.storage_outlined,
            title: 'Verilerim',
            onTap: onDataTap,
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _SettingsTile(
            icon: Icons.info_outline_rounded,
            title: 'Kaynaklar ve lisanslar',
            onTap: onLicensesTap,
          ),
          Divider(height: 1, color: colors.outlineVariant),
          _SettingsTile(
            icon: Icons.logout_rounded,
            title: 'Çıkış yap',
            isDestructive: true,
            onTap: onLogoutTap,
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;
    final fg = isDestructive ? colors.error : colors.onSurface;
    final muted = isDestructive ? colors.error : colors.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.touch),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: muted),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(title, style: text.bodyLarge?.copyWith(color: fg)),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Icon(Icons.chevron_right_rounded, size: 20, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
