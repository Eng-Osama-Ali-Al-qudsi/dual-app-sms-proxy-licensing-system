import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../../audit_logs/presentation/providers/audit_log_providers.dart';
import '../../../device_activation/domain/entities/device_request.dart';
import '../../../licensing/presentation/providers/licensing_providers.dart';
import '../../data/repositories/firebase_device_approval_repository.dart';
import '../../domain/entities/approved_device.dart';
import '../../domain/repositories/device_approval_repository.dart';

final deviceApprovalRepositoryProvider = Provider<DeviceApprovalRepository>((
  ref,
) {
  return FirebaseDeviceApprovalRepository(
    database: ref.watch(firebaseDatabaseProvider),
    licenseRepository: ref.watch(licenseRepositoryProvider),
    auditLogRepository: ref.watch(auditLogRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
});

final allDeviceRequestsStreamProvider = StreamProvider<List<DeviceRequest>>((
  ref,
) {
  return ref.watch(deviceApprovalRepositoryProvider).watchAllRequests();
});

final allDevicesStreamProvider = StreamProvider<List<ApprovedDevice>>((ref) {
  return ref.watch(deviceApprovalRepositoryProvider).watchAllDevices();
});
