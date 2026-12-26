import '../../../../core/errors/result.dart';

/// Read-only snapshot of `/administrators/{uid}` verification result.
final class AdminCheckResult {
  const AdminCheckResult({
    required this.uid,
    required this.exists,
    required this.active,
    this.role,
  });

  final String uid;
  final bool exists;
  final bool active;
  final String? role;

  bool get isVerifiedAdmin => exists && active && role == 'admin';
}

/// Pure domain contract for debug-only live Firebase verification.
///
/// Strictly READ-ONLY on Realtime Database (never writes data, never sends SMS).
abstract interface class FirebaseDiagnosticsRepository {
  Stream<bool> watchConnected();
  String? get currentUid;
  Future<Result<String>> signInWithEmailPassword({
    required String email,
    required String password,
  });
  Future<Result<AdminCheckResult>> readAdministratorRecord(String uid);
  Future<Result<void>> signOut();
}
