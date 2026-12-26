import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/sms_queue_item.dart';
import '../../domain/repositories/sms_queue_repository.dart';
import '../../domain/services/sms_queue_transition_policy.dart';
import '../models/sms_queue_mapper.dart';

/// Live Firebase Realtime Database implementation of [SmsQueueRepository].
///
/// Uses atomic `runTransaction` on every state transition so two workers
/// cannot claim or dispatch the same SMS request concurrently.
/// Never logs `message_body` or full destination phone numbers.
final class FirebaseSmsQueueRepository implements SmsQueueRepository {
  const FirebaseSmsQueueRepository({
    required this._database,
    required this._logger,
  });

  final FirebaseDatabase _database;
  final AppLogger _logger;

  /// Streams outbound queue items assigned to [gatewayId].
  Stream<List<SmsQueueItem>> watchQueueForGateway(String gatewayId) {
    final query = _database
        .ref('sms_queue')
        .orderByChild('gateway_id')
        .equalTo(gatewayId);
    return query.onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) {
        return const <SmsQueueItem>[];
      }
      final items = <SmsQueueItem>[];
      for (final value in raw.values) {
        if (value is Map) {
          final mapped = SmsQueueMapper.fromMap(
            Map<Object?, Object?>.from(value),
          );
          if (mapped != null) {
            items.add(mapped);
          }
        }
      }
      items.sort((a, b) => b.createdAtUtc.compareTo(a.createdAtUtc));
      return items;
    });
  }

  @override
  Future<Result<SmsQueueItem>> claimNextAtomic({
    required String requestId,
    required String claimToken,
  }) {
    return _runStateTransaction(
      requestId: requestId,
      operation: 'claimNextAtomic',
      mutate: (current) {
        final item = SmsQueueMapper.fromMap(current);
        if (item == null || !SmsQueueTransitionPolicy.canClaim(item)) {
          return null;
        }
        final next = _copyStringKeyMap(current);
        next['status'] = SmsQueueStatus.processing.toWire();
        next['claim_token'] = claimToken;
        next['claimed_at'] = ServerValue.timestamp;
        next['processing_attempts'] = item.processingAttempts + 1;
        next['updated_at'] = ServerValue.timestamp;
        next.remove('dispatch_started_at');
        next.remove('sent_intent_result');
        next.remove('sent_result_code');
        next.remove('sent_at');
        return next;
      },
    );
  }

  @override
  Future<Result<SmsQueueItem>> recordDispatchStarted({
    required String requestId,
    required String claimToken,
  }) {
    return _runStateTransaction(
      requestId: requestId,
      operation: 'recordDispatchStarted',
      mutate: (current) {
        final item = SmsQueueMapper.fromMap(current);
        if (item == null ||
            item.status != SmsQueueStatus.processing ||
            item.claimToken != claimToken ||
            item.hasDispatchStarted) {
          return null;
        }
        final next = _copyStringKeyMap(current);
        next['dispatch_started_at'] = ServerValue.timestamp;
        next['updated_at'] = ServerValue.timestamp;
        next.remove('sent_intent_result');
        next.remove('sent_result_code');
        next.remove('sent_at');
        return next;
      },
    );
  }

  @override
  Future<Result<SmsQueueItem>> markSent({
    required String requestId,
    required String claimToken,
  }) {
    return _runStateTransaction(
      requestId: requestId,
      operation: 'markSent',
      mutate: (current) {
        final item = SmsQueueMapper.fromMap(current);
        if (item == null ||
            !SmsQueueTransitionPolicy.canMarkSent(
              item,
              claimToken: claimToken,
              sentIntentResult: SentIntentResult.ok,
            )) {
          return null;
        }
        final next = _copyStringKeyMap(current);
        next['status'] = SmsQueueStatus.sent.toWire();
        next['sent_intent_result'] = SentIntentResult.ok.toWire();
        next['sent_at'] = ServerValue.timestamp;
        next['updated_at'] = ServerValue.timestamp;
        return next;
      },
    );
  }

  @override
  Future<Result<SmsQueueItem>> markFailed({
    required String requestId,
    required String claimToken,
    required String failureReason,
  }) {
    final safeReason = failureReason.trim().isEmpty
        ? SmsQueueTransitionPolicy.ambiguousFailureReason
        : failureReason.trim();
    return _runStateTransaction(
      requestId: requestId,
      operation: 'markFailed',
      mutate: (current) {
        final item = SmsQueueMapper.fromMap(current);
        if (item == null || item.status != SmsQueueStatus.processing) {
          return null;
        }
        final isClaimOwner = item.claimToken == claimToken;
        final isAmbiguousOverride =
            item.hasDispatchStarted &&
            safeReason == SmsQueueTransitionPolicy.ambiguousFailureReason;
        if (!isClaimOwner && !isAmbiguousOverride) {
          return null;
        }
        final next = _copyStringKeyMap(current);
        next['status'] = SmsQueueStatus.failed.toWire();
        next['claim_token'] = claimToken;
        next['failure_reason'] = safeReason.length > 240
            ? safeReason.substring(0, 240)
            : safeReason;
        next['updated_at'] = ServerValue.timestamp;
        next.remove('sent_at');
        return next;
      },
    );
  }

  @override
  Future<Result<SmsQueueItem>> markRetryPending({
    required String requestId,
    required String claimToken,
    required String failureReason,
    SentIntentResult? sentIntentResult,
    int? sentResultCode,
  }) {
    final safeReason = failureReason.trim().isEmpty
        ? 'send_failed_generic'
        : failureReason.trim();
    return _runStateTransaction(
      requestId: requestId,
      operation: 'markRetryPending',
      mutate: (current) {
        final item = SmsQueueMapper.fromMap(current);
        if (item == null ||
            item.status != SmsQueueStatus.processing ||
            item.processingAttempts >= SmsQueueTransitionPolicy.maxAttempts) {
          return null;
        }
        if (item.hasDispatchStarted &&
            (item.claimToken != claimToken ||
                sentIntentResult != SentIntentResult.failed ||
                sentResultCode == null)) {
          return null;
        }
        final next = _copyStringKeyMap(current);
        next['status'] = SmsQueueStatus.retryPending.toWire();
        next['claim_token'] = claimToken;
        next['failure_reason'] = safeReason.length > 240
            ? safeReason.substring(0, 240)
            : safeReason;
        next['updated_at'] = ServerValue.timestamp;
        next.remove('sent_at');
        if (sentIntentResult != null) {
          next['sent_intent_result'] = sentIntentResult.toWire();
        }
        if (sentResultCode != null) {
          next['sent_result_code'] = sentResultCode;
        }
        return next;
      },
    );
  }

  Future<Result<SmsQueueItem>> _runStateTransaction({
    required String requestId,
    required String operation,
    required Map<String, Object?>? Function(Map<Object?, Object?> current)
    mutate,
  }) async {
    try {
      final ref = _database.ref('sms_queue/$requestId');
      final txResult = await ref.runTransaction((Object? value) {
        if (value == null) {
          return Transaction.abort();
        }
        if (value is! Map) {
          return Transaction.abort();
        }
        final updated = mutate(Map<Object?, Object?>.from(value));
        if (updated == null) {
          return Transaction.abort();
        }
        return Transaction.success(updated);
      });

      if (!txResult.committed) {
        return Err<SmsQueueItem>(
          ConflictFailure(
            code: 'transaction_aborted',
            message: 'Queue state transition aborted ($operation).',
          ),
        );
      }

      final snapshotVal = txResult.snapshot.value;
      if (snapshotVal is! Map) {
        return const Err<SmsQueueItem>(
          UnexpectedFailure(
            code: 'invalid_queue_snapshot',
            message: 'Unexpected queue snapshot after transaction.',
          ),
        );
      }
      final mapped = SmsQueueMapper.fromMap(
        Map<Object?, Object?>.from(snapshotVal),
      );
      if (mapped == null) {
        return const Err<SmsQueueItem>(
          UnexpectedFailure(
            code: 'invalid_queue_record',
            message: 'Queue record could not be parsed after transaction.',
          ),
        );
      }
      return Success<SmsQueueItem>(mapped);
    } on FirebaseException catch (e) {
      _logger.warning(
        'Queue transaction denied',
        tag: 'Queue',
        metadata: <String, Object?>{
          'operation': operation,
          'request_id': requestId,
          'error_code': e.code,
        },
      );
      return Err<SmsQueueItem>(
        ForbiddenFailure(
          code: e.code,
          message: 'Queue update rejected ($operation: ${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      _logger.error(
        'Queue transaction error',
        tag: 'Queue',
        metadata: <String, Object?>{
          'operation': operation,
          'request_id': requestId,
        },
        error: e,
      );
      return Err<SmsQueueItem>(
        UnexpectedFailure(
          code: 'queue_tx_failed',
          message: 'Queue transaction failed ($operation).',
          cause: e,
        ),
      );
    }
  }

  static Map<String, Object?> _copyStringKeyMap(Map<Object?, Object?> raw) {
    return <String, Object?>{
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };
  }
}
