import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/l10n/labels.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/pills.dart';
import 'package:ascendfit/core/widgets/segmented_choice.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/onboarding_controller.dart';
import '../application/onboarding_state.dart';
import 'summary_screen.dart';
import 'widgets/onboarding_scaffold.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  static const _dayOptions = [2, 3, 4, 5, 6];
  static const _minuteOptions = [45, 60, 75, 90];
  static const _equipmentOptions = [
    Equipment.barbell,
    Equipment.dumbbell,
    Equipment.machine,
    Equipment.cable,
    Equipment.pullUpBar,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return OnboardingScaffold(
      step: 4,
      title: AppStrings.scheduleTitle,
      subtitle: AppStrings.scheduleSubtitle,
      ctaLabel: AppStrings.next,
      onCta: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const SummaryScreen())),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Section(
            title: AppStrings.experienceTitle,
            child: SegmentedChoice<ExperienceLevel>(
              selected: state.experience,
              onChanged: controller.setExperience,
              options: [
                for (final level in ExperienceLevel.values)
                  SegmentOption(value: level, label: experienceLabel(level)),
              ],
            ),
          ),
          _Section(
            title: AppStrings.daysTitle,
            child: Row(
              children: [
                for (var i = 0; i < _dayOptions.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ChoicePill(
                      label: '${_dayOptions[i]}',
                      selected: state.daysPerWeek == _dayOptions[i],
                      onTap: () => controller.setDays(_dayOptions[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _Section(
            title: AppStrings.placeTitle,
            child: SegmentedChoice<TrainingPlace>(
              selected: state.place,
              onChanged: controller.setPlace,
              options: const [
                SegmentOption(
                  value: TrainingPlace.gym,
                  label: AppStrings.placeGym,
                  icon: Icons.fitness_center_rounded,
                ),
                SegmentOption(
                  value: TrainingPlace.home,
                  label: AppStrings.placeHome,
                  icon: Icons.home_rounded,
                ),
              ],
            ),
          ),
          _Section(
            title: AppStrings.equipmentTitle,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final item in _equipmentOptions)
                  FilterPill(
                    label: equipmentLabel(item),
                    selected: state.equipment.contains(item),
                    onTap: () => controller.toggleEquipment(item),
                  ),
              ],
            ),
          ),
          _Section(
            title: AppStrings.durationTitle,
            isLast: true,
            child: Row(
              children: [
                for (var i = 0; i < _minuteOptions.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ChoicePill(
                      label: AppStrings.minutes(_minuteOptions[i]),
                      selected: state.sessionMinutes == _minuteOptions[i],
                      onTap: () =>
                          controller.setSessionMinutes(_minuteOptions[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.isLast = false,
  });

  final String title;
  final Widget child;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.textStyles.bodyLarge),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}
