import '../../../../core/errors/result.dart';
import '../entities/sms_queue_item.dart';

/// Pure domain contract mirroring RTDB queue operations (real Firebase adapter
/// remains BLOCKED until Stage 4 live setup completes).
abstract interface class SmsQueueRepository {
  /// Atomically claims a `queued` or eligible `retry_pending` item using
  /// Firebase `runTransaction` in the live backend.
  Future<Result<SmsQueueItem>> claimNextAtomic({
    required String requestId,
    required String claimToken,
  });

  /// Records `dispatch_started_at` in RTDB BEFORE `SmsManager` is invoked.
  /// If this call fails, the proxy MUST NOT send the SMS.
  Future<Result<SmsQueueItem>> recordDispatchStarted({
    required String requestId,
    required String claimToken,
  });

  /// Marks item `sent` ONLY after `sentIntent` returns `Activity.RESULT_OK`.
  Future<Result<SmsQueueItem>> markSent({
    required String requestId,
    required String claimToken,
  });

  /// Marks item `failed` (including `dispatch_ambiguous_no_auto_retry`).
  Future<Result<SmsQueueItem>> markFailed({
    required String requestId,
    required String claimToken,
    required String failureReason,
  });

  /// Moves item to `retry_pending` only if allowed by [SmsQueueTransitionPolicy].
  Future<Result<SmsQueueItem>> markRetryPending({
    required String requestId,
    required String claimToken,
    required String failureReason,
    SentIntentResult? sentIntentResult,
    int? sentResultCode,
  });
}
