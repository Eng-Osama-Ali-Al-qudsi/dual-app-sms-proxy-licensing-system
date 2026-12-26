import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/core/errors/failures.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/core/platform/sms_platform_contract.dart';
import 'package:sms_proxy_app/src/core/utils/clock.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/domain/repositories/sms_delivery_repository.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/domain/services/sms_rate_limiter.dart';
import 'package:sms_proxy_app/src/features/sms_queue/domain/entities/sms_queue_item.dart';
import 'package:sms_proxy_app/src/features/sms_queue/domain/repositories/sms_queue_repository.dart';
import 'package:sms_proxy_app/src/features/sms_queue/domain/services/sms_queue_transition_policy.dart';
import 'package:sms_proxy_app/src/features/sms_queue/domain/usecases/dispatch_queue_item_usecase.dart';

final class _FixedClock implements Clock {
  const _FixedClock(this.value);
  final DateTime value;
  @override
  DateTime nowUtc() => value;
}

final class _FakeQueueRepo implements SmsQueueRepository {
  _FakeQueueRepo({this.failDispatchStarted = false});

  final bool failDispatchStarted;
  final List<String> calls = <String>[];
  String? lastFailureReason;
  SentIntentResult? lastRetrySentIntentResult;
  int? lastRetrySentCode;

  SmsQueueItem _makeItem(SmsQueueStatus status, {String? reason}) {
    final t = DateTime.utc(2026, 12, 26);
    return SmsQueueItem(
      requestId: 'req_00000001',
      userId: 'user_0000001',
      gatewayId: 'gw_000000001',
      deviceId: 'dev_00000001',
      licenseId: 'lic_00000001',
      destinationPhone: '+967770000099',
      messageBody: 'Test',
      status: status,
      processingAttempts: 1,
      createdAtUtc: t,
      updatedAtUtc: t,
      claimToken: 'claim_123456',
      claimedAtUtc: t,
      dispatchStartedAtUtc: status == SmsQueueStatus.sent ? t : null,
      failureReason: reason,
    );
  }

  @override
  Future<Result<SmsQueueItem>> claimNextAtomic({
    required String requestId,
    required String claimToken,
  }) async {
    calls.add('claim');
    return Success<SmsQueueItem>(_makeItem(SmsQueueStatus.processing));
  }

  @override
  Future<Result<SmsQueueItem>> recordDispatchStarted({
    required String requestId,
    required String claimToken,
  }) async {
    calls.add('recordDispatchStarted');
    if (failDispatchStarted) {
      return const Err<SmsQueueItem>(
        NetworkFailure(message: 'Failed to record dispatch_started_at'),
      );
    }
    return Success<SmsQueueItem>(_makeItem(SmsQueueStatus.processing));
  }

  @override
  Future<Result<SmsQueueItem>> markSent({
    required String requestId,
    required String claimToken,
  }) async {
    calls.add('markSent');
    return Success<SmsQueueItem>(_makeItem(SmsQueueStatus.sent));
  }

  @override
  Future<Result<SmsQueueItem>> markFailed({
    required String requestId,
    required String claimToken,
    required String failureReason,
  }) async {
    calls.add('markFailed:$failureReason');
    lastFailureReason = failureReason;
    return Success<SmsQueueItem>(
      _makeItem(SmsQueueStatus.failed, reason: failureReason),
    );
  }

  @override
  Future<Result<SmsQueueItem>> markRetryPending({
    required String requestId,
    required String claimToken,
    required String failureReason,
    SentIntentResult? sentIntentResult,
    int? sentResultCode,
  }) async {
    calls.add('markRetryPending:$failureReason');
    lastRetrySentIntentResult = sentIntentResult;
    lastRetrySentCode = sentResultCode;
    return Success<SmsQueueItem>(
      _makeItem(SmsQueueStatus.retryPending, reason: failureReason),
    );
  }
}

final class _FakeDeliveryRepo implements SmsDeliveryRepository {
  _FakeDeliveryRepo({
    this.sendSmsGranted = true,
    this.simState = SimCardState.ready,
    this.online = true,
    this.sendFailure,
  });

  final bool sendSmsGranted;
  final SimCardState simState;
  final bool online;
  final Failure? sendFailure;
  int sendCalls = 0;

  @override
  Future<Result<SmsPermissionStatus>> getPermissionStatus() async =>
      Success<SmsPermissionStatus>(
        SmsPermissionStatus(
          sendSmsGranted: sendSmsGranted,
          postNotificationsGranted: true,
        ),
      );

  @override
  Future<Result<SmsPermissionStatus>> requestPermissions() =>
      getPermissionStatus();

  @override
  Future<Result<SimCardState>> getSimState() async =>
      Success<SimCardState>(simState);

  @override
  Future<Result<bool>> isNetworkConnected() async => Success<bool>(online);

  @override
  Future<Result<bool>> startGatewayService() async => const Success<bool>(true);

  @override
  Future<Result<bool>> stopGatewayService() async => const Success<bool>(true);

  @override
  Future<Result<bool>> isGatewayServiceRunning() async =>
      const Success<bool>(false);

  @override
  Future<Result<SmsHandoffReceipt>> sendSms({
    required String requestId,
    required String claimToken,
    required String destinationPhone,
    required String messageBody,
  }) async {
    sendCalls += 1;
    if (sendFailure != null) {
      return Err<SmsHandoffReceipt>(sendFailure!);
    }
    return Success<SmsHandoffReceipt>(
      SmsHandoffReceipt(requestId: requestId, accepted: true, totalParts: 1),
    );
  }
}

SmsQueueItem _queuedItem({
  SmsQueueStatus status = SmsQueueStatus.queued,
  int attempts = 0,
  DateTime? claimedAtUtc,
  DateTime? dispatchStartedAtUtc,
  SentIntentResult? sentIntentResult,
}) {
  final t = DateTime.utc(2026, 12, 26, 10, 0);
  return SmsQueueItem(
    requestId: 'req_00000001',
    userId: 'user_0000001',
    gatewayId: 'gw_000000001',
    deviceId: 'dev_00000001',
    licenseId: 'lic_00000001',
    destinationPhone: '+967770000099',
    messageBody: 'Hello',
    status: status,
    processingAttempts: attempts,
    createdAtUtc: t,
    updatedAtUtc: t,
    claimToken: status == SmsQueueStatus.processing ? 'claim_123456' : null,
    claimedAtUtc: claimedAtUtc,
    dispatchStartedAtUtc: dispatchStartedAtUtc,
    sentIntentResult: sentIntentResult,
  );
}

void main() {
  final now = DateTime.utc(2026, 12, 26, 10, 5);
  final futureExpiry = now.add(const Duration(days: 10));

  group('SmsQueueTransitionPolicy', () {
    test('blocks re-claim and retry_pending after dispatch_started_at without proven sentIntent failure', () {
      final ambiguousProcessing = _queuedItem(
        status: SmsQueueStatus.processing,
        attempts: 1,
        claimedAtUtc: now.subtract(const Duration(minutes: 5)),
        dispatchStartedAtUtc: now.subtract(const Duration(minutes: 4)),
      );

      expect(
        SmsQueueTransitionPolicy.canScheduleRetry(
          ambiguousProcessing,
          claimToken: 'claim_123456',
          nowUtc: now,
        ),
        isFalse,
      );
      expect(
        SmsQueueTransitionPolicy.staleLeaseResolution(ambiguousProcessing),
        SmsQueueStatus.failed,
      );

      final badRetryItem = _queuedItem(
        status: SmsQueueStatus.retryPending,
        attempts: 1,
        dispatchStartedAtUtc: now.subtract(const Duration(minutes: 2)),
      );
      expect(SmsQueueTransitionPolicy.canClaim(badRetryItem), isFalse);
    });

    test(
      'allows retry_pending and re-claim when sentIntent proves failure',
      () {
        final processing = _queuedItem(
          status: SmsQueueStatus.processing,
          attempts: 1,
          claimedAtUtc: now.subtract(const Duration(seconds: 10)),
          dispatchStartedAtUtc: now.subtract(const Duration(seconds: 5)),
        );

        expect(
          SmsQueueTransitionPolicy.canScheduleRetry(
            processing,
            claimToken: 'claim_123456',
            nowUtc: now,
            sentIntentResult: SentIntentResult.failed,
            sentResultCode: 4,
          ),
          isTrue,
        );

        final provenRetry = _queuedItem(
          status: SmsQueueStatus.retryPending,
          attempts: 1,
          dispatchStartedAtUtc: now.subtract(const Duration(seconds: 5)),
          sentIntentResult: SentIntentResult.failed,
        );
        expect(SmsQueueTransitionPolicy.canClaim(provenRetry), isTrue);
      },
    );

    test('requires dispatch_started_at and sentIntent OK to mark sent', () {
      final noDispatch = _queuedItem(
        status: SmsQueueStatus.processing,
        attempts: 1,
      );
      expect(
        SmsQueueTransitionPolicy.canMarkSent(
          noDispatch,
          claimToken: 'claim_123456',
          sentIntentResult: SentIntentResult.ok,
        ),
        isFalse,
      );

      final withDispatch = _queuedItem(
        status: SmsQueueStatus.processing,
        attempts: 1,
        dispatchStartedAtUtc: now,
      );
      expect(
        SmsQueueTransitionPolicy.canMarkSent(
          withDispatch,
          claimToken: 'claim_123456',
          sentIntentResult: SentIntentResult.ok,
        ),
        isTrue,
      );
    });
  });

  group('DispatchQueueItemUseCase', () {
    test(
      'aborts BEFORE sending when recording dispatch_started_at fails',
      () async {
        final queueRepo = _FakeQueueRepo(failDispatchStarted: true);
        final deliveryRepo = _FakeDeliveryRepo();
        final useCase = DispatchQueueItemUseCase(
          queueRepository: queueRepo,
          deliveryRepository: deliveryRepo,
          rateLimiter: SmsRateLimiter(),
          clock: _FixedClock(now),
        );

        final res = await useCase(
          item: _queuedItem(),
          claimToken: 'claim_123456',
          licenseExpiresAtUtc: futureExpiry,
          isLicenseActive: true,
        );

        expect(res.isFailure, isTrue);
        expect(deliveryRepo.sendCalls, 0);
        expect(queueRepo.calls, <String>['claim', 'recordDispatchStarted']);
      },
    );

    test('rejects expired license, offline, permission denied, and no SIM before claiming', () async {
      final cases =
          <
            String,
            ({
              bool active,
              DateTime exp,
              bool online,
              bool perm,
              SimCardState sim,
              String code,
            })
          >{
            'expired': (
              active: true,
              exp: now.subtract(const Duration(seconds: 1)),
              online: true,
              perm: true,
              sim: SimCardState.ready,
              code: 'license_expired',
            ),
            'offline': (
              active: true,
              exp: futureExpiry,
              online: false,
              perm: true,
              sim: SimCardState.ready,
              code: 'offline',
            ),
            'permission': (
              active: true,
              exp: futureExpiry,
              online: true,
              perm: false,
              sim: SimCardState.ready,
              code: 'permission_denied',
            ),
            'no_sim': (
              active: true,
              exp: futureExpiry,
              online: true,
              perm: true,
              sim: SimCardState.absent,
              code: 'no_sim',
            ),
          };

      for (final entry in cases.entries) {
        final queueRepo = _FakeQueueRepo();
        final deliveryRepo = _FakeDeliveryRepo(
          online: entry.value.online,
          sendSmsGranted: entry.value.perm,
          simState: entry.value.sim,
        );
        final useCase = DispatchQueueItemUseCase(
          queueRepository: queueRepo,
          deliveryRepository: deliveryRepo,
          rateLimiter: SmsRateLimiter(),
          clock: _FixedClock(now),
        );

        final res = await useCase(
          item: _queuedItem(),
          claimToken: 'claim_123456',
          licenseExpiresAtUtc: entry.value.exp,
          isLicenseActive: entry.value.active,
        );

        expect(res.failureOrNull?.code, entry.value.code, reason: entry.key);
        expect(queueRepo.calls, isEmpty, reason: entry.key);
        expect(deliveryRepo.sendCalls, 0, reason: entry.key);
      }
    });

    test('does NOT mark sent synchronously on handoff; waits for sentIntent reconciliation', () async {
      final queueRepo = _FakeQueueRepo();
      final deliveryRepo = _FakeDeliveryRepo();
      final useCase = DispatchQueueItemUseCase(
        queueRepository: queueRepo,
        deliveryRepository: deliveryRepo,
        rateLimiter: SmsRateLimiter(),
        clock: _FixedClock(now),
      );

      final handoff = await useCase(
        item: _queuedItem(),
        claimToken: 'claim_123456',
        licenseExpiresAtUtc: futureExpiry,
        isLicenseActive: true,
      );

      expect(handoff.isSuccess, isTrue);
      expect(deliveryRepo.sendCalls, 1);
      expect(queueRepo.calls, <String>['claim', 'recordDispatchStarted']);
      expect(queueRepo.calls, isNot(contains('markSent')));

      await useCase.reconcileLedgerEntry(
        entry: DispatchLedgerEntry(
          requestId: 'req_00000001',
          state: DispatchLedgerState.sentOk,
          sentResultCode: -1,
          updatedAtUtc: now,
          pendingSync: true,
        ),
        claimToken: 'claim_123456',
      );
      expect(queueRepo.calls, contains('markSent'));
    });

    test('marks ambiguous/reboot entries failed with dispatch_ambiguous_no_auto_retry and never auto-retries', () async {
      final queueRepo = _FakeQueueRepo();
      final deliveryRepo = _FakeDeliveryRepo();
      final useCase = DispatchQueueItemUseCase(
        queueRepository: queueRepo,
        deliveryRepository: deliveryRepo,
        rateLimiter: SmsRateLimiter(),
        clock: _FixedClock(now),
      );

      await useCase.reconcileLedgerEntry(
        entry: DispatchLedgerEntry(
          requestId: 'req_00000001',
          state: DispatchLedgerState.ambiguousNoAutoRetry,
          errorCode: SmsMethodChannelConstants.ambiguousFailureReason,
          updatedAtUtc: now,
          pendingSync: true,
        ),
        claimToken: 'claim_123456',
      );

      expect(queueRepo.lastFailureReason, 'dispatch_ambiguous_no_auto_retry');

      await useCase.reconcileLedgerEntry(
        entry: DispatchLedgerEntry(
          requestId: 'req_00000001',
          state: DispatchLedgerState.sendFailedConfirmed,
          sentResultCode: 4,
          errorCode: 'send_failed_no_service',
          updatedAtUtc: now,
          pendingSync: true,
        ),
        claimToken: 'claim_123456',
      );

      expect(queueRepo.lastRetrySentIntentResult, SentIntentResult.failed);
      expect(queueRepo.lastRetrySentCode, 4);
    });

    test('marks failed with dispatch_ambiguous_no_auto_retry when native handoff fails ambiguously', () async {
      final queueRepo = _FakeQueueRepo();
      final deliveryRepo = _FakeDeliveryRepo(
        sendFailure: const ConflictFailure(
          code: 'dispatch_ambiguous_no_auto_retry',
          message: 'Ambiguous handoff',
        ),
      );
      final useCase = DispatchQueueItemUseCase(
        queueRepository: queueRepo,
        deliveryRepository: deliveryRepo,
        rateLimiter: SmsRateLimiter(),
        clock: _FixedClock(now),
      );

      final res = await useCase(
        item: _queuedItem(),
        claimToken: 'claim_123456',
        licenseExpiresAtUtc: futureExpiry,
        isLicenseActive: true,
      );

      expect(res.isFailure, isTrue);
      expect(queueRepo.lastFailureReason, 'dispatch_ambiguous_no_auto_retry');
      expect(
        queueRepo.calls,
        contains('markFailed:dispatch_ambiguous_no_auto_retry'),
      );
    });

    test('long Arabic multipart message never marks sent prematurely and blocks auto-retry on partial failure', () async {
      final queueRepo = _FakeQueueRepo();
      final deliveryRepo = _FakeDeliveryRepo();
      final useCase = DispatchQueueItemUseCase(
        queueRepository: queueRepo,
        deliveryRepository: deliveryRepo,
        rateLimiter: SmsRateLimiter(),
        clock: _FixedClock(now),
      );

      final longArabicBody =
          'رسالة عربية طويلة لاختبار التقسيم إلى عدة أجزاء ' * 3;
      final item = SmsQueueItem(
        requestId: 'req_arabic_multi1',
        userId: 'user_0000001',
        gatewayId: 'gw_000000001',
        deviceId: 'dev_00000001',
        licenseId: 'lic_00000001',
        destinationPhone: '+967770000099',
        messageBody: longArabicBody,
        status: SmsQueueStatus.queued,
        processingAttempts: 0,
        createdAtUtc: now,
        updatedAtUtc: now,
      );

      final handoff = await useCase(
        item: item,
        claimToken: 'claim_123456',
        licenseExpiresAtUtc: futureExpiry,
        isLicenseActive: true,
      );
      expect(handoff.isSuccess, isTrue);
      expect(queueRepo.calls, isNot(contains('markSent')));

      // Partial failure surfaced by native MultipartDispatchTracker -> ambiguous_no_auto_retry
      await useCase.reconcileLedgerEntry(
        entry: DispatchLedgerEntry(
          requestId: 'req_arabic_multi1',
          state: DispatchLedgerState.ambiguousNoAutoRetry,
          errorCode: SmsMethodChannelConstants.ambiguousFailureReason,
          updatedAtUtc: now,
          pendingSync: true,
        ),
        claimToken: 'claim_123456',
      );
      expect(queueRepo.lastFailureReason, 'dispatch_ambiguous_no_auto_retry');
      expect(queueRepo.calls, isNot(contains('markSent')));
    });
  });

  group('SmsRateLimiter', () {
    test('enforces per-gateway sliding window limit', () {
      final limiter = SmsRateLimiter(
        maxPerWindow: 2,
        window: const Duration(minutes: 1),
      );

      expect(limiter.allowSend(gatewayId: 'gw1', nowUtc: now), isTrue);
      expect(limiter.allowSend(gatewayId: 'gw1', nowUtc: now), isTrue);
      expect(limiter.allowSend(gatewayId: 'gw1', nowUtc: now), isFalse);
      expect(limiter.remaining(gatewayId: 'gw1', nowUtc: now), 0);

      // Different gateway has its own budget.
      expect(limiter.allowSend(gatewayId: 'gw2', nowUtc: now), isTrue);

      // After window elapses, slots recover.
      expect(
        limiter.allowSend(
          gatewayId: 'gw1',
          nowUtc: now.add(const Duration(seconds: 61)),
        ),
        isTrue,
      );
    });
  });
}
