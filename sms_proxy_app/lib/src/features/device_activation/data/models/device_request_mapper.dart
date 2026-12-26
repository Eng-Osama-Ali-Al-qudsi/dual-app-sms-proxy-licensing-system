import '../../domain/entities/device_request.dart';

/// Pure Dart mapper for RTDB `/device_requests/{requestId}` records.
abstract final class DeviceRequestMapper {
  static DeviceRequest? fromMap(Map<Object?, Object?> raw) {
    final requestId = raw['request_id'];
    final userId = raw['user_id'];
    final deviceId = raw['device_id'];
    final gatewayId = raw['gateway_id'];
    final productId = raw['product_id'];
    final statusRaw = raw['status'];
    final requestedMs = raw['requested_at'];

    if (requestId is! String ||
        userId is! String ||
        deviceId is! String ||
        gatewayId is! String ||
        productId is! String ||
        statusRaw is! String ||
        requestedMs is! int) {
      return null;
    }

    try {
      final channelRaw = raw['activation_channel'];
      final channel = channelRaw is String
          ? ActivationChannel.fromWire(channelRaw)
          : ActivationChannel.manual;
      final reviewedMs = raw['reviewed_at'] is int
          ? raw['reviewed_at']! as int
          : null;

      return DeviceRequest(
        requestId: requestId,
        userId: userId,
        deviceId: deviceId,
        gatewayId: gatewayId,
        productId: productId,
        contactPhone: raw['contact_phone'] is String
            ? raw['contact_phone']! as String
            : null,
        activationChannel: channel,
        deviceLabel: raw['device_label'] is String
            ? raw['device_label']! as String
            : null,
        status: DeviceRequestStatus.fromWire(statusRaw),
        requestedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          requestedMs,
          isUtc: true,
        ),
        reviewedBy: raw['reviewed_by'] is String
            ? raw['reviewed_by']! as String
            : null,
        reviewedAtUtc: reviewedMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(reviewedMs, isUtc: true),
        rejectionReason: raw['rejection_reason'] is String
            ? raw['rejection_reason']! as String
            : null,
      );
    } on FormatException {
      return null;
    }
  }
}
