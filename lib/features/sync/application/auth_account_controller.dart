import 'package:ascendfit/features/sync/application/sync_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authAccountControllerProvider = Provider<AuthAccountController>((ref) {
  return AuthAccountController(ref);
});

class AuthAccountController {
  AuthAccountController(this._ref);

  final Ref _ref;

  bool get isFirebaseReady => _ref.read(firebaseInitializedProvider);

  User? get currentUser =>
      isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  Future<User> registerOrLinkEmail({
    required String email,
    required String password,
  }) async {
    if (!isFirebaseReady) {
      throw StateError('Firebase bu ortamda başlatılmadı.');
    }
    final cleanEmail = email.trim();
    final auth = FirebaseAuth.instance;
    final credential = EmailAuthProvider.credential(
      email: cleanEmail,
      password: password,
    );

    final current = auth.currentUser;
    if (current != null && current.isAnonymous) {
      try {
        final linked = await current.linkWithCredential(credential);
        final user = linked.user;
        if (user != null) return user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'credential-already-in-use') {
          final signedIn = await auth.signInWithCredential(credential);
          final user = signedIn.user;
          if (user != null) return user;
        }
        rethrow;
      }
    }

    if (current != null && !current.isAnonymous) {
      return current;
    }

    final created = await auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final user = created.user;
    if (user == null) {
      throw StateError('Hesap oluşturulamadı.');
    }
    return user;
  }

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isFirebaseReady) {
      throw StateError('Firebase bu ortamda başlatılmadı.');
    }
    final result = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user;
    if (user == null) {
      throw StateError('Giriş yapılamadı.');
    }
    return user;
  }

  Future<void> signOut() async {
    if (!isFirebaseReady) return;
    await FirebaseAuth.instance.signOut();
  }
}
