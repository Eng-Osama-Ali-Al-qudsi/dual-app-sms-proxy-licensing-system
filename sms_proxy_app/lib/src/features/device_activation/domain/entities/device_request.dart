/// Activation channel choices matching `firebase/firebase_rtdb_rules.json`.
enum ActivationChannel {
  whatsapp,
  phone,
  manual;

  String toWire() => name;

  static ActivationChannel fromWire(String raw) => switch (raw) {
    'whatsapp' => ActivationChannel.whatsapp,
    'phone' => ActivationChannel.phone,
    'manual' => ActivationChannel.manual,
    _ => throw FormatException('Unknown activation channel: $raw'),
  };
}

/// Request lifecycle status matching RTDB rules.
enum DeviceRequestStatus {
  pending,
  approved,
  rejected;

  String toWire() => name;

  static DeviceRequestStatus fromWire(String raw) => switch (raw) {
    'pending' => DeviceRequestStatus.pending,
    'approved' => DeviceRequestStatus.approved,
    'rejected' => DeviceRequestStatus.rejected,
    _ => throw FormatException('Unknown device request status: $raw'),
  };
}

/// Pure domain entity representing a device activation request under `/device_requests`.
final class DeviceRequest {
  const DeviceRequest({
    required this.requestId,
    required this.userId,
    required this.deviceId,
    required this.gatewayId,
    required this.productId,
    required this.status,
    required this.requestedAtUtc,
    this.contactPhone,
    this.activationChannel = ActivationChannel.whatsapp,
    this.deviceLabel,
    this.reviewedBy,
    this.reviewedAtUtc,
    this.rejectionReason,
  });

  final String requestId;
  final String userId;
  final String deviceId;
  final String gatewayId;
  final String productId;
  final String? contactPhone;
  final ActivationChannel activationChannel;
  final String? deviceLabel;
  final DeviceRequestStatus status;
  final DateTime requestedAtUtc;
  final String? reviewedBy;
  final DateTime? reviewedAtUtc;
  final String? rejectionReason;
}
