import '../../domain/entities/license_record.dart';

/// Pure Dart mapper for RTDB `/licenses/{licenseId}` records.
abstract final class LicenseMapper {
  static LicenseRecord? fromMap(Map<Object?, Object?> raw) {
    final licenseId = raw['license_id'];
    final userId = raw['user_id'];
    final deviceId = raw['device_id'];
    final productId = raw['product_id'];
    final statusRaw = raw['status'];
    final activatedMs = raw['activated_at'];
    final expiresMs = raw['expires_at'];
    final revision = raw['revision'];
    final updatedMs = raw['updated_at'];

    if (licenseId is! String ||
        userId is! String ||
        deviceId is! String ||
        productId is! String ||
        statusRaw is! String ||
        activatedMs is! int ||
        expiresMs is! int ||
        revision is! int ||
        updatedMs is! int) {
      return null;
    }

    try {
      return LicenseRecord(
        licenseId: licenseId,
        userId: userId,
        deviceId: deviceId,
        productId: productId,
        status: LicenseStatus.fromWire(statusRaw),
        activatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          activatedMs,
          isUtc: true,
        ),
        expiresAtUtc: DateTime.fromMillisecondsSinceEpoch(
          expiresMs,
          isUtc: true,
        ),
        revision: revision,
        updatedBy: raw['updated_by'] is String
            ? raw['updated_by']! as String
            : null,
        updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          updatedMs,
          isUtc: true,
        ),
      );
    } on FormatException {
      return null;
    }
  }
}
