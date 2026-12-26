import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

/// Firebase-backed [AuthRepository] that checks `/administrators/{uid}` read-only.
///
/// Never stores or logs passwords, tokens, or emails.
final class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required this._auth,
    required this._database,
    required this._logger,
  });

  final FirebaseAuth _auth;
  final FirebaseDatabase _database;
  final AppLogger _logger;
  AuthSession? _cachedSession;

  @override
  AuthSession? get currentSession {
    final user = _auth.currentUser;
    if (user == null) {
      _cachedSession = null;
      return null;
    }
    if (_cachedSession != null && _cachedSession!.uid == user.uid) {
      return _cachedSession;
    }
    return AuthSession(uid: user.uid, isAdmin: false);
  }

  @override
  Stream<AuthSession?> watchSession() {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) {
        _cachedSession = null;
        return null;
      }
      final isAdmin = await _checkIsActiveAdmin(user.uid);
      final session = AuthSession(uid: user.uid, isAdmin: isAdmin);
      _cachedSession = session;
      return session;
    });
  }

  @override
  Future<Result<AuthSession>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final emailResult = Validators.email(email);
    if (emailResult.isFailure) {
      return Err<AuthSession>(emailResult.failureOrNull!);
    }
    if (password.isEmpty) {
      return const Err<AuthSession>(
        ValidationFailure(
          code: 'required_field',
          message: 'Password is required.',
        ),
      );
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: emailResult.dataOrNull!,
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null || uid.isEmpty) {
        return const Err<AuthSession>(
          UnauthorizedFailure(
            code: 'missing_uid',
            message: 'Sign-in succeeded without a valid user identifier.',
          ),
        );
      }

      final isAdmin = await _checkIsActiveAdmin(uid);
      final session = AuthSession(uid: uid, isAdmin: isAdmin);
      _cachedSession = session;
      _logger.info(
        'Authenticated session established',
        tag: 'Auth',
        metadata: <String, Object?>{'uid': uid, 'is_admin': isAdmin},
      );
      return Success<AuthSession>(session);
    } on FirebaseAuthException catch (e) {
      _logger.warning(
        'Sign-in rejected',
        tag: 'Auth',
        metadata: <String, Object?>{'error_code': e.code},
      );
      return Err<AuthSession>(
        UnauthorizedFailure(
          code: e.code,
          message: 'Authentication failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      _logger.error('Unexpected sign-in error', tag: 'Auth', error: e);
      return Err<AuthSession>(
        UnexpectedFailure(
          code: 'auth_unexpected',
          message: 'Unable to sign in right now.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _auth.signOut();
      _cachedSession = null;
      _logger.info('Session signed out', tag: 'Auth');
      return const Success<void>(null);
    } catch (e) {
      _logger.error('Sign-out failed', tag: 'Auth', error: e);
      return Err<void>(
        UnexpectedFailure(
          code: 'sign_out_failed',
          message: 'Unable to sign out right now.',
          cause: e,
        ),
      );
    }
  }

  Future<bool> _checkIsActiveAdmin(String uid) async {
    try {
      final snapshot = await _database.ref('administrators/$uid').get();
      if (!snapshot.exists || snapshot.value is! Map) {
        return false;
      }
      final raw = snapshot.value! as Map<Object?, Object?>;
      return raw['active'] == true && raw['role'] == 'admin';
    } on FirebaseException {
      // Non-admins receive permission-denied or missing record — fail closed.
      return false;
    } catch (_) {
      return false;
    }
  }
}
