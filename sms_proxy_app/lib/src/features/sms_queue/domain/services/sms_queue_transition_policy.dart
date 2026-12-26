import '../entities/sms_queue_item.dart';

/// Mirrors the exact anti-duplication invariants in `firebase/firebase_rtdb_rules.json`.
abstract final class SmsQueueTransitionPolicy {
  static const int maxAttempts = 5;
  static const String ambiguousFailureReason =
      'dispatch_ambiguous_no_auto_retry';
  static const Duration staleClaimLease = Duration(seconds: 120);

  /// Returns `true` if [item] is eligible to be atomically claimed into `processing`.
  static bool canClaim(SmsQueueItem item) {
    if (item.status == SmsQueueStatus.queued) {
      return true;
    }
    if (item.status == SmsQueueStatus.retryPending) {
      if (item.processingAttempts >= maxAttempts) {
        return false;
      }
      // Once dispatch_started_at exists, re-claiming is strictly forbidden
      // unless sentIntent explicitly proved the send failed.
      return !item.hasDispatchStarted ||
          item.sentIntentResult == SentIntentResult.failed;
    }
    return false;
  }

  /// Returns `true` if [item] may move from `processing` to `sent`.
  static bool canMarkSent(
    SmsQueueItem item, {
    required String claimToken,
    required SentIntentResult sentIntentResult,
  }) {
    return item.status == SmsQueueStatus.processing &&
        item.claimToken == claimToken &&
        item.hasDispatchStarted &&
        sentIntentResult == SentIntentResult.ok;
  }

  /// Returns `true` if [item] may move from `processing` to `retry_pending`.
  static bool canScheduleRetry(
    SmsQueueItem item, {
    required String claimToken,
    required DateTime nowUtc,
    SentIntentResult? sentIntentResult,
    int? sentResultCode,
  }) {
    if (item.status != SmsQueueStatus.processing ||
        item.processingAttempts >= maxAttempts) {
      return false;
    }

    if (!item.hasDispatchStarted) {
      final isOwner = item.claimToken == claimToken;
      final isStale =
          item.claimedAtUtc != null &&
          nowUtc.difference(item.claimedAtUtc!) > staleClaimLease;
      return isOwner || isStale;
    }

    // After dispatch_started_at is recorded, retry is ONLY allowed when
    // sentIntent explicitly proved failure with a numeric result code.
    return item.claimToken == claimToken &&
        sentIntentResult == SentIntentResult.failed &&
        sentResultCode != null;
  }

  /// Returns the safe status when a claim lease expires.
  static SmsQueueStatus staleLeaseResolution(SmsQueueItem item) {
    return item.hasDispatchStarted
        ? SmsQueueStatus.failed
        : SmsQueueStatus.retryPending;
  }
}
