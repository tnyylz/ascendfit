import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/notice_card.dart';
import 'package:ascendfit/features/plan/presentation/plan_cards.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/onboarding_controller.dart';
import 'widgets/onboarding_scaffold.dart';

class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key});

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  bool _saving = false;

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      await ref.read(onboardingControllerProvider.notifier).finish();
      // Reload the saved setup: the startup gate then switches to the home screen.
      ref.invalidate(setupProvider);
      await ref.read(setupProvider.future);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(AppStrings.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingControllerProvider);
    final plan = ref.watch(onboardingPlanProvider);
    final scheme = context.colors;
    final text = context.textStyles;

    if (plan == null) {
      return OnboardingScaffold(
        step: 5,
        title: AppStrings.summaryTitle,
        subtitle: AppStrings.planUnavailable,
        ctaLabel: AppStrings.back,
        onCta: () => Navigator.of(context).maybePop(),
        child: const SizedBox.shrink(),
      );
    }

    final physiqueName =
        AppStrings.physique[state.physiqueId]?.name ?? state.physiqueId;
    final goalName = goalNoun(state.goal);
    final warnings = <String>[
      for (final w in plan.target.warnings) nutritionWarningText(w),
      for (final w in plan.program.warnings) programWarningText(w),
    ];

    return OnboardingScaffold(
      step: 5,
      title: AppStrings.summaryTitle,
      subtitle: AppStrings.summarySubtitle(goalName, physiqueName),
      ctaLabel: _saving ? AppStrings.saving : AppStrings.startPlan,
      ctaEnabled: !_saving,
      onCta: _finish,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NutritionTargetCard(target: plan.target, goalChip: goalName),
          const SizedBox(height: AppSpacing.md),
          WeeklyProgramCard(
            program: plan.program,
            meta: AppStrings.programMeta(
              state.daysPerWeek,
              state.sessionMinutes,
            ),
          ),
          for (final message in warnings) ...[
            const SizedBox(height: AppSpacing.md),
            NoticeCard(text: message),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.disclaimer,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
