import 'package:ascendfit/data/providers.dart';
import 'package:ascendfit/domain/models/user_setup.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The saved onboarding result, or null if onboarding is not completed yet.
final setupProvider = FutureProvider<UserSetup?>((ref) {
  return ref.watch(profileRepositoryProvider).getSetup();
});
