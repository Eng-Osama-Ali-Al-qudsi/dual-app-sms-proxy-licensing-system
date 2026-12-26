import '../../domain/entities/approved_device.dart';

/// Pure Dart mapper for RTDB `/devices/{deviceId}` records.
abstract final class ApprovedDeviceMapper {
  static ApprovedDevice? fromMap(Map<Object?, Object?> raw) {
    final deviceId = raw['device_id'];
    final ownerUid = raw['owner_uid'];
    final gatewayId = raw['gateway_id'];
    final statusRaw = raw['approval_status'];
    final createdMs = raw['created_at'];
    final updatedMs = raw['updated_at'];

    if (deviceId is! String ||
        ownerUid is! String ||
        gatewayId is! String ||
        statusRaw is! String ||
        createdMs is! int ||
        updatedMs is! int) {
      return null;
    }

    try {
      return ApprovedDevice(
        deviceId: deviceId,
        ownerUid: ownerUid,
        gatewayId: gatewayId,
        licenseId: raw['license_id'] is String
            ? raw['license_id']! as String
            : null,
        deviceLabel: raw['device_label'] is String
            ? raw['device_label']! as String
            : null,
        approvalStatus: DeviceApprovalStatus.fromWire(statusRaw),
        approvedBy: raw['approved_by'] is String
            ? raw['approved_by']! as String
            : null,
        approvedAtUtc: _parseMs(raw['approved_at']),
        lastSeenAtUtc: _parseMs(raw['last_seen_at']),
        createdAtUtc: DateTime.fromMillisecondsSinceEpoch(
          createdMs,
          isUtc: true,
        ),
        updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          updatedMs,
          isUtc: true,
        ),
      );
    } on FormatException {
      return null;
    }
  }

  static DateTime? _parseMs(Object? value) => value is int
      ? DateTime.fromMillisecondsSinceEpoch(value, isUtc: true)
      : null;
}
