import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
    auth: ref.watch(firebaseAuthProvider),
    database: ref.watch(firebaseDatabaseProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final authSessionStreamProvider = StreamProvider<AuthSession?>((ref) {
  return ref.watch(authRepositoryProvider).watchSession();
});

final class SignInFormState {
  const SignInFormState({
    this.isSubmitting = false,
    this.errorCode,
    this.session,
  });

  final bool isSubmitting;
  final String? errorCode;
  final AuthSession? session;
}

final class SignInController extends Notifier<SignInFormState> {
  @override
  SignInFormState build() => const SignInFormState();

  Future<bool> signIn({required String email, required String password}) async {
    state = const SignInFormState(isSubmitting: true);
    final result = await ref
        .read(authRepositoryProvider)
        .signInWithEmailPassword(email: email, password: password);
    if (result.isFailure) {
      state = SignInFormState(errorCode: result.failureOrNull?.code);
      return false;
    }
    state = SignInFormState(session: result.dataOrNull);
    return true;
  }

  Future<void> signOut() async {
    state = const SignInFormState(isSubmitting: true);
    await ref.read(authRepositoryProvider).signOut();
    state = const SignInFormState();
  }
}

final signInControllerProvider =
    NotifierProvider<SignInController, SignInFormState>(SignInController.new);
