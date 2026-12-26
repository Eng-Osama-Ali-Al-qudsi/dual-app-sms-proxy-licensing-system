import '../../../../core/errors/result.dart';
import '../entities/audit_log_entry.dart';

/// Append-only audit log contract.
abstract interface class AuditLogRepository {
  Future<Result<void>> append(AuditLogEntry entry);
}
