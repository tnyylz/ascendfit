import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/app_typography.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/utils/number_format.dart';
import 'package:ascendfit/core/widgets/number_stepper_card.dart';
import 'package:ascendfit/core/widgets/segmented_choice.dart';
import 'package:ascendfit/domain/models/enums.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/onboarding_controller.dart';
import 'goal_screen.dart';
import 'widgets/onboarding_scaffold.dart';

class BodyInfoScreen extends ConsumerStatefulWidget {
  const BodyInfoScreen({super.key});

  @override
  ConsumerState<BodyInfoScreen> createState() => _BodyInfoScreenState();
}

class _BodyInfoScreenState extends ConsumerState<BodyInfoScreen> {
  late final TextEditingController _bodyFat;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(onboardingControllerProvider).bodyFatPct;
    _bodyFat = TextEditingController(
      text: saved == null ? '' : formatDecimal(saved),
    );
  }

  @override
  void dispose() {
    _bodyFat.dispose();
    super.dispose();
  }

  void _onBodyFatChanged(String value) {
    final controller = ref.read(onboardingControllerProvider.notifier);
    final cleaned = value.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) {
      controller.setBodyFat(null);
    } else {
      // Unparsable text counts as invalid (0 is below the allowed range).
      controller.setBodyFat(double.tryParse(cleaned) ?? 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final scheme = context.colors;
    final text = context.textStyles;
    final showBodyFatError = !state.bodyFatValid;

    return OnboardingScaffold(
      step: 1,
      title: AppStrings.bodyTitle,
      subtitle: AppStrings.bodySubtitle,
      ctaLabel: AppStrings.next,
      ctaEnabled: state.bodyInfoValid,
      onCta: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const GoalScreen()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedChoice<Sex>(
            selected: state.sex,
            onChanged: controller.setSex,
            options: const [
              SegmentOption(
                value: Sex.male,
                label: AppStrings.male,
                icon: Icons.male_rounded,
              ),
              SegmentOption(
                value: Sex.female,
                label: AppStrings.female,
                icon: Icons.female_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          NumberStepperCard(
            label: AppStrings.age,
            valueText: '${state.age}',
            decrementLabel: AppStrings.decreaseAge,
            incrementLabel: AppStrings.increaseAge,
            onDecrement: () => controller.setAge(state.age - 1),
            onIncrement: () => controller.setAge(state.age + 1),
          ),
          const SizedBox(height: AppSpacing.md),
          NumberStepperCard(
            label: AppStrings.height,
            valueText: formatDecimal(state.heightCm),
            unit: AppStrings.unitCm,
            decrementLabel: AppStrings.decreaseHeight,
            incrementLabel: AppStrings.increaseHeight,
            onDecrement: () => controller.setHeight(state.heightCm - 1),
            onIncrement: () => controller.setHeight(state.heightCm + 1),
          ),
          const SizedBox(height: AppSpacing.md),
          NumberStepperCard(
            label: AppStrings.weight,
            valueText: formatDecimal(state.weightKg),
            unit: AppStrings.unitKg,
            decrementLabel: AppStrings.decreaseWeight,
            incrementLabel: AppStrings.increaseWeight,
            onDecrement: () => controller.setWeight(state.weightKg - 0.5),
            onIncrement: () => controller.setWeight(state.weightKg + 0.5),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.bodyFatLabel,
            style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            controller: _bodyFat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              LengthLimitingTextInputFormatter(4),
            ],
            onChanged: _onBodyFatChanged,
            style: text.bodyMedium?.tabular,
            decoration: InputDecoration(
              hintText: AppStrings.bodyFatHint,
              suffixText: '%',
              filled: true,
              fillColor: scheme.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              border: _border(scheme.outlineVariant),
              enabledBorder: _border(scheme.outlineVariant),
              focusedBorder: _border(
                showBodyFatError ? scheme.error : scheme.primary,
                width: 1.5,
              ),
              errorText: showBodyFatError ? AppStrings.bodyFatError : null,
              errorBorder: _border(scheme.error),
              focusedErrorBorder: _border(scheme.error, width: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
