/// Lifecycle status of a registered SMS Gateway matching RTDB rules.
enum GatewayStatus {
  active,
  inactive,
  suspended;

  String toWire() => name;

  static GatewayStatus fromWire(String raw) => switch (raw) {
    'active' => GatewayStatus.active,
    'inactive' => GatewayStatus.inactive,
    'suspended' => GatewayStatus.suspended,
    _ => throw FormatException('Unknown gateway status: $raw'),
  };
}

/// Pure domain entity describing a registered Android SMS Gateway.
final class GatewayInfo {
  const GatewayInfo({
    required this.gatewayId,
    required this.ownerUid,
    required this.phoneE164,
    required this.status,
    required this.maxSmsPerMinute,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    this.name,
    this.online = false,
    this.lastHeartbeatAtUtc,
  });

  final String gatewayId;
  final String ownerUid;
  final String? name;
  final String phoneE164;
  final GatewayStatus status;
  final bool online;
  final DateTime? lastHeartbeatAtUtc;
  final int maxSmsPerMinute;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  bool get isActive => status == GatewayStatus.active;
}
