import '../../../../core/errors/result.dart';
import '../entities/auth_session.dart';

/// Pure domain contract for authentication and admin-role verification.
///
/// NOTE: Client-side [AuthSession.isAdmin] drives UI visibility only.
/// True authorization is strictly enforced by Firebase Realtime Database rules.
abstract interface class AuthRepository {
  AuthSession? get currentSession;
  Stream<AuthSession?> watchSession();
  Future<Result<AuthSession>> signInWithEmailPassword({
    required String email,
    required String password,
  });
  Future<Result<void>> signOut();
}
