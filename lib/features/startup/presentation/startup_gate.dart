import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/features/home/presentation/home_screen.dart';
import 'package:ascendfit/features/onboarding/presentation/welcome_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/startup_providers.dart';

/// Decides what to show first: onboarding for new users, home otherwise.
class StartupGate extends ConsumerWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(setupProvider);

    return setup.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(AppStrings.somethingWrong),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: AppStrings.retry,
                  onPressed: () => ref.invalidate(setupProvider),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (value) =>
          value == null ? const WelcomeScreen() : const HomeScreen(),
    );
  }
}
