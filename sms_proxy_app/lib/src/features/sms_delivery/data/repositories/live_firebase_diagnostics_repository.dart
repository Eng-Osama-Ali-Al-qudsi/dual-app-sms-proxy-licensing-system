import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/repositories/firebase_diagnostics_repository.dart';

/// Debug-only, strictly read-only Firebase diagnostics adapter.
///
/// Never persists or logs email passwords, ID tokens, or write operations.
final class LiveFirebaseDiagnosticsRepository
    implements FirebaseDiagnosticsRepository {
  const LiveFirebaseDiagnosticsRepository({
    required this._auth,
    required this._database,
  });

  final FirebaseAuth _auth;
  final FirebaseDatabase _database;

  @override
  Stream<bool> watchConnected() {
    return _database.ref('.info/connected').onValue.map((event) {
      final value = event.snapshot.value;
      return value == true;
    });
  }

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<Result<String>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null || uid.isEmpty) {
        return const Err<String>(
          UnauthorizedFailure(
            code: 'missing_uid',
            message: 'Sign-in succeeded without a valid user UID.',
          ),
        );
      }
      return Success<String>(uid);
    } on FirebaseAuthException catch (e) {
      return Err<String>(
        UnauthorizedFailure(
          code: e.code,
          message: 'Authentication failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<String>(
        UnexpectedFailure(
          code: 'auth_unexpected',
          message: 'Authentication error (${e.runtimeType}).',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<AdminCheckResult>> readAdministratorRecord(String uid) async {
    try {
      final snapshot = await _database.ref('administrators/$uid').get();
      if (!snapshot.exists || snapshot.value == null) {
        return Success<AdminCheckResult>(
          AdminCheckResult(uid: uid, exists: false, active: false),
        );
      }
      final raw = snapshot.value;
      if (raw is! Map) {
        return Err<AdminCheckResult>(
          ValidationFailure(
            code: 'invalid_admin_record',
            message: 'Unexpected administrators/$uid record format.',
          ),
        );
      }
      final active = raw['active'] == true;
      final role = raw['role'] is String ? raw['role']! as String : null;
      return Success<AdminCheckResult>(
        AdminCheckResult(uid: uid, exists: true, active: active, role: role),
      );
    } on FirebaseException catch (e) {
      return Err<AdminCheckResult>(
        ForbiddenFailure(
          code: e.code,
          message: 'Reading administrators/$uid failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<AdminCheckResult>(
        UnexpectedFailure(
          code: 'admin_read_unexpected',
          message: 'Reading administrators/$uid failed (${e.runtimeType}).',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _auth.signOut();
      return const Success<void>(null);
    } catch (e) {
      return Err<void>(
        UnexpectedFailure(
          code: 'sign_out_failed',
          message: 'Sign-out failed (${e.runtimeType}).',
          cause: e,
        ),
      );
    }
  }
}
