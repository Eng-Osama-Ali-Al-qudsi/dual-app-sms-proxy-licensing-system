import '../../../../core/errors/result.dart';
import '../entities/license_record.dart';

/// Pure domain contract for licensing management.
abstract interface class LicenseRepository {
  Stream<List<LicenseRecord>> watchAllLicenses();
  Future<Result<LicenseRecord>> issueLicense({
    required String licenseId,
    required String userId,
    required String deviceId,
    required String productId,
    required String adminUid,
    required LicenseStatus status,
    required Duration duration,
  });
  Future<Result<LicenseRecord>> updateLicenseStatus({
    required String licenseId,
    required String adminUid,
    required LicenseStatus newStatus,
    DateTime? newExpiresAtUtc,
  });
}
