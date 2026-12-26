/// Strict lifecycle statuses matching `firebase/firebase_rtdb_rules.json`.
enum SmsQueueStatus {
  queued,
  processing,
  sent,
  failed,
  retryPending;

  String toWire() => switch (this) {
    SmsQueueStatus.queued => 'queued',
    SmsQueueStatus.processing => 'processing',
    SmsQueueStatus.sent => 'sent',
    SmsQueueStatus.failed => 'failed',
    SmsQueueStatus.retryPending => 'retry_pending',
  };

  static SmsQueueStatus fromWire(String raw) => switch (raw) {
    'queued' => SmsQueueStatus.queued,
    'processing' => SmsQueueStatus.processing,
    'sent' => SmsQueueStatus.sent,
    'failed' => SmsQueueStatus.failed,
    'retry_pending' => SmsQueueStatus.retryPending,
    _ => throw FormatException('Unknown SMS queue status: $raw'),
  };
}

/// Result returned by Android `sentIntent`.
enum SentIntentResult {
  ok,
  failed;

  String toWire() => switch (this) {
    SentIntentResult.ok => 'ok',
    SentIntentResult.failed => 'failed',
  };
}

/// Pure domain representation of a queued outbound SMS request.
final class SmsQueueItem {
  const SmsQueueItem({
    required this.requestId,
    required this.userId,
    required this.gatewayId,
    required this.deviceId,
    required this.licenseId,
    required this.destinationPhone,
    required this.messageBody,
    required this.status,
    required this.processingAttempts,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    this.claimToken,
    this.claimedAtUtc,
    this.dispatchStartedAtUtc,
    this.sentIntentResult,
    this.sentResultCode,
    this.sentAtUtc,
    this.failureReason,
  });

  final String requestId;
  final String userId;
  final String gatewayId;
  final String deviceId;
  final String licenseId;
  final String destinationPhone;
  final String messageBody;
  final SmsQueueStatus status;
  final int processingAttempts;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final String? claimToken;
  final DateTime? claimedAtUtc;
  final DateTime? dispatchStartedAtUtc;
  final SentIntentResult? sentIntentResult;
  final int? sentResultCode;
  final DateTime? sentAtUtc;
  final String? failureReason;

  bool get hasDispatchStarted => dispatchStartedAtUtc != null;
}
