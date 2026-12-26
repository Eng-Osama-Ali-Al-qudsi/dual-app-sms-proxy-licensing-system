/// Device approval statuses matching `firebase/firebase_rtdb_rules.json`.
enum DeviceApprovalStatus {
  approved,
  rejected,
  revoked;

  String toWire() => name;

  static DeviceApprovalStatus fromWire(String raw) => switch (raw) {
    'approved' => DeviceApprovalStatus.approved,
    'rejected' => DeviceApprovalStatus.rejected,
    'revoked' => DeviceApprovalStatus.revoked,
    _ => throw FormatException('Unknown device approval status: $raw'),
  };
}

/// Pure domain entity representing a device record under `/devices/{deviceId}`.
final class ApprovedDevice {
  const ApprovedDevice({
    required this.deviceId,
    required this.ownerUid,
    required this.gatewayId,
    required this.approvalStatus,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    this.licenseId,
    this.deviceLabel,
    this.approvedBy,
    this.approvedAtUtc,
    this.lastSeenAtUtc,
  });

  final String deviceId;
  final String ownerUid;
  final String gatewayId;
  final String? licenseId;
  final String? deviceLabel;
  final DeviceApprovalStatus approvalStatus;
  final String? approvedBy;
  final DateTime? approvedAtUtc;
  final DateTime? lastSeenAtUtc;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  bool get isApproved => approvalStatus == DeviceApprovalStatus.approved;
}
