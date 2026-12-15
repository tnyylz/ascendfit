import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/notice_card.dart';
import 'package:ascendfit/core/widgets/selectable_surface.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/onboarding_controller.dart';
import 'physique_screen.dart';
import 'widgets/onboarding_scaffold.dart';

class GoalScreen extends ConsumerWidget {
  const GoalScreen({super.key});

  static const _icons = <Goal, IconData>{
    Goal.gainMuscle: Icons.fitness_center_rounded,
    Goal.loseFat: Icons.local_fire_department_rounded,
    Goal.maintain: Icons.balance_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return OnboardingScaffold(
      step: 2,
      title: AppStrings.goalTitle,
      subtitle: AppStrings.goalSubtitle,
      ctaLabel: AppStrings.next,
      ctaEnabled: !state.goalBlocked,
      onCta: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const PhysiqueScreen())),
      child: Column(
        children: [
          for (final goal in Goal.values) ...[
            _GoalCard(
              goal: goal,
              icon: _icons[goal]!,
              selected: state.goal == goal,
              onTap: () => controller.setGoal(goal),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (state.goalBlocked)
            const NoticeCard(
              text: AppStrings.goalUnderweightWarning,
              tone: NoticeTone.error,
            ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final Goal goal;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;

    return SelectableSurface(
      selected: selected,
      onTap: onTap,
      minHeight: 92,
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Row(
        children: [
          Container(
            width: AppSpacing.touch,
            height: AppSpacing.touch,
            decoration: BoxDecoration(
              color: selected
                  ? scheme.surface
                  : Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(AppRadius.input),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Icon(
              icon,
              size: 24,
              color: selected ? scheme.primary : scheme.onSurface,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goalOptionTitle(goal), style: text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  goalOptionDescription(goal),
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 24,
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ],
      ),
    );
  }
}
