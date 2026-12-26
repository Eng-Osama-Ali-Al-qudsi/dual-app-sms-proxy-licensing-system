import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/platform/sms_platform_contract.dart';
import '../../../../core/utils/clock.dart';
import '../../../sms_delivery/domain/repositories/sms_delivery_repository.dart';
import '../../../sms_delivery/domain/services/sms_rate_limiter.dart';
import '../entities/sms_queue_item.dart';
import '../repositories/sms_queue_repository.dart';
import '../services/sms_queue_transition_policy.dart';

/// Strict, crash-safe SMS dispatch orchestrator:
/// 1. Validates pre-conditions (license expiry, network, permissions, SIM, rate limit).
/// 2. Atomically claims item via `SmsQueueRepository.claimNextAtomic`.
/// 3. Records `dispatch_started_at` in RTDB **before** calling `SmsManager`.
///    If recording fails, aborts immediately without sending.
/// 4. Invokes native `SmsManager` (which synchronously commits `request_id` to
///    local SharedPreferences before invoking Android telephony).
/// 5. Never marks `sent` synchronously; `sent` is set later by `sentIntent`.
/// 6. Never auto-retries ambiguous post-dispatch outcomes; marks `failed` with
///    `failure_reason = "dispatch_ambiguous_no_auto_retry"`.
final class DispatchQueueItemUseCase {
  const DispatchQueueItemUseCase({
    required this._queueRepository,
    required this._deliveryRepository,
    required this._rateLimiter,
    required this._clock,
  });

  final SmsQueueRepository _queueRepository;
  final SmsDeliveryRepository _deliveryRepository;
  final SmsRateLimiter _rateLimiter;
  final Clock _clock;

  Future<Result<SmsHandoffReceipt>> call({
    required SmsQueueItem item,
    required String claimToken,
    required DateTime licenseExpiresAtUtc,
    required bool isLicenseActive,
  }) async {
    final nowUtc = _clock.nowUtc();

    // 1. Validate server-derived license status & expiry before claiming.
    if (!isLicenseActive || !licenseExpiresAtUtc.isAfter(nowUtc)) {
      return const Err<SmsHandoffReceipt>(
        ForbiddenFailure(
          code: 'license_expired',
          message: 'License is expired or inactive.',
        ),
      );
    }

    // 2. Check network connectivity.
    final onlineResult = await _deliveryRepository.isNetworkConnected();
    if (onlineResult.isFailure || onlineResult.dataOrNull != true) {
      return Err<SmsHandoffReceipt>(
        onlineResult.failureOrNull ??
            const NetworkFailure(
              code: 'offline',
              message: 'Internet connection is required to dispatch SMS.',
            ),
      );
    }

    // 3. Check runtime permission and SIM readiness BEFORE claiming.
    final permResult = await _deliveryRepository.getPermissionStatus();
    if (permResult.isFailure || permResult.dataOrNull?.sendSmsGranted != true) {
      return Err<SmsHandoffReceipt>(
        permResult.failureOrNull ??
            const ForbiddenFailure(
              code: 'permission_denied',
              message: 'SEND_SMS permission is required.',
            ),
      );
    }

    final simResult = await _deliveryRepository.getSimState();
    final simState = simResult.dataOrNull;
    if (simResult.isFailure || simState != SimCardState.ready) {
      return Err<SmsHandoffReceipt>(
        simResult.failureOrNull ??
            PlatformFailure(
              code: simState == SimCardState.absent
                  ? 'no_sim'
                  : 'sim_not_ready',
              message: 'SIM card is unavailable or not ready.',
            ),
      );
    }

    // 4. Validate eligibility and rate limit.
    if (!SmsQueueTransitionPolicy.canClaim(item)) {
      return const Err<SmsHandoffReceipt>(
        ConflictFailure(
          code: 'not_claimable',
          message: 'Queue item is not eligible for claiming.',
        ),
      );
    }

    if (!_rateLimiter.allowSend(gatewayId: item.gatewayId, nowUtc: nowUtc)) {
      return const Err<SmsHandoffReceipt>(
        ConflictFailure(
          code: 'rate_limit_exceeded',
          message: 'Gateway SMS rate limit exceeded.',
        ),
      );
    }

    // 5. Atomic claim via repository (`runTransaction` in live Firebase).
    final claimResult = await _queueRepository.claimNextAtomic(
      requestId: item.requestId,
      claimToken: claimToken,
    );
    if (claimResult.isFailure) {
      return Err<SmsHandoffReceipt>(claimResult.failureOrNull!);
    }

    // 6. Record `dispatch_started_at` in RTDB STRICTLY BEFORE calling SmsManager.
    //    If this fails, DO NOT send the SMS!
    final markStartedResult = await _queueRepository.recordDispatchStarted(
      requestId: item.requestId,
      claimToken: claimToken,
    );
    if (markStartedResult.isFailure) {
      return Err<SmsHandoffReceipt>(markStartedResult.failureOrNull!);
    }

    // 7. Invoke native SmsManager (persists request_id synchronously before handoff).
    final sendResult = await _deliveryRepository.sendSms(
      requestId: item.requestId,
      claimToken: claimToken,
      destinationPhone: item.destinationPhone,
      messageBody: item.messageBody,
    );

    if (sendResult.isFailure) {
      final failure = sendResult.failureOrNull!;
      // Any ambiguous error or duplicate block MUST fail closed with NO auto-retry.
      final reason =
          failure.code == 'permission_denied' ||
              failure.code == 'no_sim' ||
              failure.code == 'sim_not_ready' ||
              failure.code == 'invalid_arguments'
          ? failure.code
          : SmsQueueTransitionPolicy.ambiguousFailureReason;
      await _queueRepository.markFailed(
        requestId: item.requestId,
        claimToken: claimToken,
        failureReason: reason,
      );
      return Err<SmsHandoffReceipt>(failure);
    }

    // Do NOT mark `sent` here! Wait for Android `sentIntent` callback reconciliation.
    return sendResult;
  }

  /// Reconciles a `sentIntent` or reboot-recovery ledger entry into RTDB.
  Future<Result<SmsQueueItem>> reconcileLedgerEntry({
    required DispatchLedgerEntry entry,
    required String claimToken,
  }) {
    return switch (entry.state) {
      DispatchLedgerState.sentOk => _queueRepository.markSent(
        requestId: entry.requestId,
        claimToken: claimToken,
      ),
      DispatchLedgerState.sendFailedConfirmed =>
        _queueRepository.markRetryPending(
          requestId: entry.requestId,
          claimToken: claimToken,
          failureReason: entry.errorCode ?? 'send_failed_generic',
          sentIntentResult: SentIntentResult.failed,
          sentResultCode: entry.sentResultCode,
        ),
      DispatchLedgerState.ambiguousNoAutoRetry ||
      DispatchLedgerState.dispatchStarted => _queueRepository.markFailed(
        requestId: entry.requestId,
        claimToken: claimToken,
        failureReason: SmsQueueTransitionPolicy.ambiguousFailureReason,
      ),
    };
  }
}
