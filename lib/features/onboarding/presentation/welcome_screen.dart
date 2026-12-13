import 'package:ascendfit/core/graphics/welcome_illustration.dart';
import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:material_ui/material_ui.dart';

import 'body_info_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.textStyles;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: AppSpacing.xl,
                        height: AppSpacing.xl,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                        ),
                        child: Icon(
                          Icons.trending_up_rounded,
                          size: 20,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(AppStrings.appName, style: text.titleMedium),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppCard(
                              padding: EdgeInsets.all(AppSpacing.lg),
                              child: WelcomeIllustration(),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              AppStrings.welcomeTitle,
                              style: text.headlineLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              AppStrings.welcomeSubtitle,
                              style: text.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  PrimaryButton(
                    label: AppStrings.start,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BodyInfoScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  QuietButton(
                    label: AppStrings.haveAccount,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text(AppStrings.comingSoon)),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
