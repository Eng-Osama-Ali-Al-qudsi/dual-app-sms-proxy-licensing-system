import '../../../../core/errors/result.dart';
import '../../../device_activation/domain/entities/device_request.dart';
import '../../../licensing/domain/entities/license_record.dart';
import '../entities/approved_device.dart';

/// Pure domain contract for trusted administrator device approval workflows.
abstract interface class DeviceApprovalRepository {
  Stream<List<DeviceRequest>> watchAllRequests();
  Stream<List<ApprovedDevice>> watchAllDevices();
  Future<Result<ApprovedDevice>> approveRequest({
    required DeviceRequest request,
    required String adminUid,
    required String licenseId,
    required LicenseStatus licenseStatus,
    required Duration licenseDuration,
  });
  Future<Result<void>> rejectRequest({
    required DeviceRequest request,
    required String adminUid,
    required String reason,
  });
  Future<Result<void>> revokeDevice({
    required String deviceId,
    required String adminUid,
  });
}
