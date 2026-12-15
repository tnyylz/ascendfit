import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../theme/context_x.dart';

/// Back button, progress bar and "n/5" label shown on onboarding steps.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.step,
    required this.onBack,
    this.total = 5,
  });

  final int step;
  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Row(
      children: [
        Semantics(
          button: true,
          label: AppStrings.back,
          child: Material(
            color: scheme.surface,
            clipBehavior: Clip.antiAlias,
            shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
            child: InkWell(
              onTap: onBack,
              child: const SizedBox(
                width: AppSpacing.touch,
                height: AppSpacing.touch,
                child: Icon(Icons.arrow_back_rounded, size: 24),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: Container(
              height: AppSpacing.sm,
              color: scheme.outlineVariant,
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: AppMotion.progressFill,
                curve: AppMotion.emphasized,
                alignment: Alignment.centerLeft,
                widthFactor: step / total,
                heightFactor: 1,
                child: Container(color: scheme.primary),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          AppStrings.stepOf(step),
          style: context.textStyles.labelMedium
              ?.copyWith(color: scheme.onSurfaceVariant)
              .tabular,
        ),
      ],
    );
  }
}
