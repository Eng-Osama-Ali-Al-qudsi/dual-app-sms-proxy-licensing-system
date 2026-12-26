import '../../domain/entities/sms_queue_item.dart';

/// Pure Dart mapper between RTDB `/sms_queue/{requestId}` maps and [SmsQueueItem].
abstract final class SmsQueueMapper {
  static SmsQueueItem? fromMap(Map<Object?, Object?> raw) {
    final requestId = raw['request_id'];
    final userId = raw['user_id'];
    final gatewayId = raw['gateway_id'];
    final deviceId = raw['device_id'];
    final licenseId = raw['license_id'];
    final destinationPhone = raw['destination_phone'];
    final messageBody = raw['message_body'];
    final statusRaw = raw['status'];
    final attempts = raw['processing_attempts'];
    final createdMs = raw['created_at'];
    final updatedMs = raw['updated_at'];

    if (requestId is! String ||
        userId is! String ||
        gatewayId is! String ||
        deviceId is! String ||
        licenseId is! String ||
        destinationPhone is! String ||
        messageBody is! String ||
        statusRaw is! String ||
        attempts is! int ||
        createdMs is! int ||
        updatedMs is! int) {
      return null;
    }

    try {
      final sentIntentRaw = raw['sent_intent_result'];
      final sentIntent = sentIntentRaw == 'ok'
          ? SentIntentResult.ok
          : (sentIntentRaw == 'failed' ? SentIntentResult.failed : null);

      return SmsQueueItem(
        requestId: requestId,
        userId: userId,
        gatewayId: gatewayId,
        deviceId: deviceId,
        licenseId: licenseId,
        destinationPhone: destinationPhone,
        messageBody: messageBody,
        status: SmsQueueStatus.fromWire(statusRaw),
        processingAttempts: attempts,
        createdAtUtc: DateTime.fromMillisecondsSinceEpoch(
          createdMs,
          isUtc: true,
        ),
        updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
          updatedMs,
          isUtc: true,
        ),
        claimToken: raw['claim_token'] is String
            ? raw['claim_token']! as String
            : null,
        claimedAtUtc: _parseUtcMs(raw['claimed_at']),
        dispatchStartedAtUtc: _parseUtcMs(raw['dispatch_started_at']),
        sentIntentResult: sentIntent,
        sentResultCode: raw['sent_result_code'] is int
            ? raw['sent_result_code']! as int
            : null,
        sentAtUtc: _parseUtcMs(raw['sent_at']),
        failureReason: raw['failure_reason'] is String
            ? raw['failure_reason']! as String
            : null,
      );
    } on FormatException {
      return null;
    }
  }

  static DateTime? _parseUtcMs(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    return null;
  }
}
