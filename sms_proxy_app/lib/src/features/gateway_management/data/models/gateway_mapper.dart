import '../../domain/entities/gateway_info.dart';

/// Pure Dart mapper between RTDB `/gateways/{gatewayId}` maps and [GatewayInfo].
abstract final class GatewayMapper {
  static GatewayInfo? fromMap(Map<Object?, Object?> raw) {
    final gatewayId = raw['gateway_id'];
    final ownerUid = raw['owner_uid'];
    final phone = raw['phone_e164'];
    final statusRaw = raw['status'];
    final maxPerMin = raw['max_sms_per_minute'];
    final createdMs = raw['created_at'];
    final updatedMs = raw['updated_at'];

    if (gatewayId is! String ||
        ownerUid is! String ||
        phone is! String ||
        statusRaw is! String ||
        maxPerMin is! int ||
        createdMs is! int ||
        updatedMs is! int) {
      return null;
    }

    final name = raw['name'] is String ? raw['name']! as String : null;
    final online = raw['online'] == true;
    final heartbeatMs = raw['last_heartbeat_at'] is int
        ? raw['last_heartbeat_at']! as int
        : null;

    try {
      return GatewayInfo(
        gatewayId: gatewayId,
        ownerUid: ownerUid,
        name: name,
        phoneE164: phone,
        status: GatewayStatus.fromWire(statusRaw),
        online: online,
        lastHeartbeatAtUtc: heartbeatMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(heartbeatMs, isUtc: true),
        maxSmsPerMinute: maxPerMin,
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
}
