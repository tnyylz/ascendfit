import 'package:ascendfit/core/graphics/silhouette.dart';
import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/selectable_surface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/onboarding_controller.dart';
import 'physique_info.dart';
import 'schedule_screen.dart';
import 'widgets/onboarding_scaffold.dart';

class PhysiqueScreen extends ConsumerWidget {
  const PhysiqueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    Widget card(String id) => _PhysiqueCard(
      id: id,
      selected: state.physiqueId == id,
      onTap: () => controller.setPhysique(id),
    );

    return OnboardingScaffold(
      step: 3,
      title: AppStrings.physiqueTitle,
      subtitle: AppStrings.physiqueSubtitle,
      ctaLabel: AppStrings.next,
      onCta: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ScheduleScreen())),
      child: Column(
        children: [
          // Two cards per row, both as tall as the taller one.
          for (var i = 0; i < physiqueOrder.length; i += 2) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: card(physiqueOrder[i])),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: card(physiqueOrder[i + 1])),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PhysiqueCard extends StatelessWidget {
  const _PhysiqueCard({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;
    final info = AppStrings.physique[id]!;
    final background = Theme.of(context).scaffoldBackgroundColor;

    return SelectableSurface(
      selected: selected,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 64,
            decoration: BoxDecoration(
              color: selected ? scheme.surface : background,
              borderRadius: BorderRadius.circular(AppRadius.input),
              border: selected
                  ? Border.all(color: scheme.outlineVariant)
                  : null,
            ),
            child: Stack(
              children: [
                Center(
                  child: Silhouette(
                    kind: silhouetteFor(id),
                    color: selected ? scheme.primary : scheme.onSurface,
                    strokeWidth: selected ? 1.75 : 1.6,
                  ),
                ),
                if (selected)
                  Positioned(
                    top: AppSpacing.xs,
                    right: AppSpacing.xs,
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: scheme.primary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(info.name, style: text.bodyLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            info.tagline,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const Spacer(),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: selected ? scheme.surface : background,
              borderRadius: BorderRadius.circular(AppRadius.full),
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
              ),
            ),
            child: Text(
              info.chip,
              style: (selected ? text.labelMedium : text.bodySmall)?.copyWith(
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
