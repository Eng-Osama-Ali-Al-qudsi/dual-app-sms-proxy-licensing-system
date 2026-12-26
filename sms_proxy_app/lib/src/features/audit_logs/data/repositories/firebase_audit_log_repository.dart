import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/audit_log_entry.dart';
import '../../domain/repositories/audit_log_repository.dart';

/// Append-only Firebase RTDB writer for `/audit_logs/{logId}`.
final class FirebaseAuditLogRepository implements AuditLogRepository {
  const FirebaseAuditLogRepository({
    required this._database,
    required this._logger,
  });

  final FirebaseDatabase _database;
  final AppLogger _logger;

  @override
  Future<Result<void>> append(AuditLogEntry entry) async {
    try {
      final payload = entry.toRtdbPayload(
        createdAtToken: ServerValue.timestamp,
      );
      await _database.ref('audit_logs/${entry.logId}').set(payload);
      return const Success<void>(null);
    } on FirebaseException catch (e) {
      _logger.warning(
        'Audit log append rejected',
        tag: 'Audit',
        metadata: <String, Object?>{
          'event_type': entry.eventType,
          'error_code': e.code,
        },
      );
      return Err<void>(
        ForbiddenFailure(
          code: e.code,
          message: 'Audit log write failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      _logger.error('Audit log append failed', tag: 'Audit', error: e);
      return Err<void>(
        UnexpectedFailure(
          code: 'audit_write_failed',
          message: 'Unable to record audit log entry.',
          cause: e,
        ),
      );
    }
  }
}
