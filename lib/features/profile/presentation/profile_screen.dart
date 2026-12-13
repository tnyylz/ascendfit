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
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({
    super.key,
    this.currentTabIndex = 4,
    this.onTabSelected,
    this.onGoalTap,
  });

  final int currentTabIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onGoalTap;

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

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
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = context.textStyles;
    final themeMode = ref.watch(themeModeProvider);
    final setup = ref.watch(setupProvider).value;
    final target = ref.watch(latestTargetProvider).value;

    final profile = setup?.profile;
    final training = setup?.training;
    final Goal goal = profile?.goal ?? Goal.gainMuscle;
    final String goalTitle = goalNoun(goal);
    final String avatarInitial =
        goalTitle.isNotEmpty ? goalTitle.characters.first.toUpperCase() : 'A';

    final String subtitleText = training != null
        ? '${AppStrings.daysMeta(training.daysPerWeek)} • ${experienceLabel(training.experience)}'
        : AppStrings.appName;

    final String weightText =
        profile != null ? '${_formatNumber(profile.weightKg)} kg' : '— kg';
    final String heightText =
        profile != null ? '${_formatNumber(profile.heightCm)} cm' : '— cm';
    final String ageText =
        profile != null ? '${profile.age} yaş' : '— yaş';

    final String targetSummary = target != null
        ? '${target.kcal} kcal • ${target.proteinG} g protein'
        : '— kcal • — g protein';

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
                  onTap: onGoalTap ??
                      () => _showInfoSheet(
                            context,
                            'Hedefim',
                            '$goalTitle — $targetSummary',
                          ),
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
                    'Tüm profil, program ve beslenme verileri cihazda yerel olarak saklanır.',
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
      bottomNavigationBar: _ProfileBottomNav(
        selectedIndex: currentTabIndex,
        onSelect: onTabSelected ?? (_) {},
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
                      style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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
                child: Text(
                  title,
                  style: text.bodyLarge?.copyWith(color: fg),
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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

class _ProfileBottomNav extends StatelessWidget {
  const _ProfileBottomNav({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _items = [
    _NavItemData(
      label: 'Bugün',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _NavItemData(
      label: 'Antrenman',
      icon: Icons.fitness_center_outlined,
      activeIcon: Icons.fitness_center_rounded,
    ),
    _NavItemData(
      label: 'Beslenme',
      icon: Icons.restaurant_outlined,
      activeIcon: Icons.restaurant_rounded,
    ),
    _NavItemData(
      label: 'İlerleme',
      icon: Icons.show_chart_outlined,
      activeIcon: Icons.show_chart_rounded,
    ),
    _NavItemData(
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.textStyles;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
          ),
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final selected = index == selectedIndex;
              final itemColor =
                  selected ? colors.primary : colors.onSurfaceVariant;

              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () => onSelect(index),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSpacing.touch),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: AppMotion.stateChange,
                          curve: AppMotion.easeOut,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? colors.primaryContainer
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 24,
                            color: itemColor,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(
                            color: itemColor,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
