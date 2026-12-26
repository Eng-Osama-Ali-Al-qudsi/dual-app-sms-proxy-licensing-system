import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../data/repositories/firebase_audit_log_repository.dart';
import '../../domain/repositories/audit_log_repository.dart';

final auditLogRepositoryProvider = Provider<AuditLogRepository>((ref) {
  return FirebaseAuditLogRepository(
    database: ref.watch(firebaseDatabaseProvider),
    logger: ref.watch(appLoggerProvider),
  );
});
