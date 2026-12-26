import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/gateway_info.dart';
import '../../domain/repositories/gateway_repository.dart';
import '../models/gateway_mapper.dart';

/// Firebase RTDB implementation of [GatewayRepository].
final class FirebaseGatewayRepository implements GatewayRepository {
  const FirebaseGatewayRepository({
    required this._database,
    required this._logger,
    required this._clock,
  });

  final FirebaseDatabase _database;
  final AppLogger _logger;
  final Clock _clock;

  @override
  Stream<List<GatewayInfo>> watchGatewaysForOwner(String ownerUid) {
    final query = _database
        .ref('gateways')
        .orderByChild('owner_uid')
        .equalTo(ownerUid);
    return query.onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) {
        return const <GatewayInfo>[];
      }
      final list = <GatewayInfo>[];
      for (final value in raw.values) {
        if (value is Map) {
          final mapped = GatewayMapper.fromMap(
            Map<Object?, Object?>.from(value),
          );
          if (mapped != null) {
            list.add(mapped);
          }
        }
      }
      list.sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
      return list;
    });
  }

  @override
  Future<Result<GatewayInfo>> registerGateway({
    required String gatewayId,
    required String ownerUid,
    required String phoneE164,
    required String name,
    int maxSmsPerMinute = 10,
  }) async {
    final idRes = Validators.identifier(gatewayId, fieldName: 'gateway_id');
    if (idRes.isFailure) return Err<GatewayInfo>(idRes.failureOrNull!);

    final phoneRes = Validators.phoneNumber(phoneE164);
    if (phoneRes.isFailure) return Err<GatewayInfo>(phoneRes.failureOrNull!);

    final nameRes = Validators.requiredText(
      name,
      fieldName: 'name',
      maxLength: 80,
    );
    if (nameRes.isFailure) return Err<GatewayInfo>(nameRes.failureOrNull!);

    if (maxSmsPerMinute < 1 || maxSmsPerMinute > 60) {
      return const Err<GatewayInfo>(
        ValidationFailure(
          code: 'invalid_rate_limit',
          message: 'max_sms_per_minute must be between 1 and 60.',
        ),
      );
    }

    final normalizedPhone = phoneRes.dataOrNull!;
    final safeId = idRes.dataOrNull!;
    final safeName = nameRes.dataOrNull!;
    final nowUtc = _clock.nowUtc();

    try {
      // 1. Write /gateways/{gatewayId} first so gateway_phone_index rule check passes.
      await _database.ref('gateways/$safeId').set(<String, Object?>{
        'gateway_id': safeId,
        'owner_uid': ownerUid,
        'name': safeName,
        'phone_e164': normalizedPhone,
        'status': GatewayStatus.active.toWire(),
        'online': true,
        'last_heartbeat_at': ServerValue.timestamp,
        'max_sms_per_minute': maxSmsPerMinute,
        'created_at': ServerValue.timestamp,
        'updated_at': ServerValue.timestamp,
      });

      // 2. Write minimal lookup entry for Stage 7 `connectByPhone`.
      await _database.ref('gateway_phone_index/$normalizedPhone').set(
        <String, Object?>{
          'gateway_id': safeId,
          'active': true,
          'updated_at': ServerValue.timestamp,
        },
      );

      _logger.info(
        'Gateway registered',
        tag: 'Gateway',
        metadata: <String, Object?>{
          'gateway_id': safeId,
          'phone': normalizedPhone,
        },
      );

      return Success<GatewayInfo>(
        GatewayInfo(
          gatewayId: safeId,
          ownerUid: ownerUid,
          name: safeName,
          phoneE164: normalizedPhone,
          status: GatewayStatus.active,
          online: true,
          lastHeartbeatAtUtc: nowUtc,
          maxSmsPerMinute: maxSmsPerMinute,
          createdAtUtc: nowUtc,
          updatedAtUtc: nowUtc,
        ),
      );
    } on FirebaseException catch (e) {
      return Err<GatewayInfo>(
        ForbiddenFailure(
          code: e.code,
          message: 'Gateway registration failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<GatewayInfo>(
        UnexpectedFailure(
          code: 'gateway_register_failed',
          message: 'Unable to register gateway.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> updateHeartbeat({
    required String gatewayId,
    required bool online,
  }) async {
    try {
      await _database.ref('gateways/$gatewayId').update(<String, Object?>{
        'online': online,
        'last_heartbeat_at': ServerValue.timestamp,
        'updated_at': ServerValue.timestamp,
      });
      return const Success<void>(null);
    } on FirebaseException catch (e) {
      return Err<void>(
        ForbiddenFailure(
          code: e.code,
          message: 'Gateway heartbeat update failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<void>(
        UnexpectedFailure(
          code: 'gateway_heartbeat_failed',
          message: 'Unable to update gateway heartbeat.',
          cause: e,
        ),
      );
    }
  }
}
