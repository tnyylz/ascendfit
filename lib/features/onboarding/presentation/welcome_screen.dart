import 'package:ascendfit/core/graphics/welcome_illustration.dart';
import 'package:ascendfit/core/l10n/app_strings.dart';
import 'package:ascendfit/core/theme/app_spacing.dart';
import 'package:ascendfit/core/theme/context_x.dart';
import 'package:ascendfit/core/widgets/app_buttons.dart';
import 'package:ascendfit/core/widgets/app_card.dart';
import 'package:ascendfit/features/home/application/home_providers.dart';
import 'package:ascendfit/features/startup/application/startup_providers.dart';
import 'package:ascendfit/features/sync/application/auth_account_controller.dart';
import 'package:ascendfit/features/sync/application/sync_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'body_info_screen.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  String _mapAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' ||
      'INVALID_LOGIN_CREDENTIALS' => 'E-posta veya şifre hatalı.',
      'invalid-email' => 'E-posta adresi geçersiz.',
      'too-many-requests' =>
        'Çok fazla deneme yapıldı, biraz sonra tekrar dene.',
      _ => e.message ?? 'Giriş hatası (${e.code}).',
    };
  }

  Future<void> _openSignInSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return _WelcomeSignInSheet(
          onSubmit: (email, password) async {
            final user = await ref
                .read(authAccountControllerProvider)
                .signInWithEmail(email: email, password: password);
            await ref
                .read(cloudSyncConsentProvider.notifier)
                .setConsentEnabled(true);
            final restored = await ref
                .read(firestoreCloudSyncServiceProvider)
                .restoreFromCloud(userId: user.uid);
            ref.invalidate(latestTargetProvider);
            ref.invalidate(activeProgramProvider);
            ref.invalidate(setupProvider);
            return (user: user, restored: restored);
          },
          mapError: _mapAuthError,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                    onPressed: () => _openSignInSheet(context, ref),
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

class _WelcomeSignInSheet extends StatefulWidget {
  const _WelcomeSignInSheet({required this.onSubmit, required this.mapError});

  final Future<({User user, bool restored})> Function(
    String email,
    String password,
  )
  onSubmit;
  final String Function(FirebaseAuthException error) mapError;

  @override
  State<_WelcomeSignInSheet> createState() => _WelcomeSignInSheetState();
}

class _WelcomeSignInSheetState extends State<_WelcomeSignInSheet> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _errorText = 'Geçerli bir e-posta gir.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _errorText = 'Şifre en az 6 karakter olmalı.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final result = await widget.onSubmit(email, pass);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            result.restored
                ? 'Giriş yapıldı ve profilin geri yüklendi: ${result.user.email ?? result.user.uid}'
                : 'Giriş yapıldı (${result.user.email ?? result.user.uid}). Bulutta kayıtlı profil bulunamadı; kurulumu tamamla.',
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = widget.mapError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          bottomInset + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Hesaba Giriş Yap', style: text.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Mevcut hesabınla oturum açarak profilini geri yükle.',
              style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-posta'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Şifre'),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorText!,
                style: text.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: _isSubmitting ? 'Giriş yapılıyor...' : 'Giriş Yap',
              onPressed: _isSubmitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
