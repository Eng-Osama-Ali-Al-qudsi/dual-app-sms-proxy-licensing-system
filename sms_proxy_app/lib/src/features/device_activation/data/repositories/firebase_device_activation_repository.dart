import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/device_request.dart';
import '../../domain/repositories/device_activation_repository.dart';
import '../models/device_request_mapper.dart';

/// Firebase RTDB implementation writing strictly `pending` requests with no
/// reviewer fields (matching anti-self-approval rules).
final class FirebaseDeviceActivationRepository
    implements DeviceActivationRepository {
  const FirebaseDeviceActivationRepository({
    required this._database,
    required this._clock,
    required this._logger,
  });

  final FirebaseDatabase _database;
  final Clock _clock;
  final AppLogger _logger;

  @override
  Stream<List<DeviceRequest>> watchRequestsForUser(String userId) {
    final query = _database
        .ref('device_requests')
        .orderByChild('user_id')
        .equalTo(userId);
    return query.onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) {
        return const <DeviceRequest>[];
      }
      final list = <DeviceRequest>[];
      for (final value in raw.values) {
        if (value is Map) {
          final mapped = DeviceRequestMapper.fromMap(
            Map<Object?, Object?>.from(value),
          );
          if (mapped != null) {
            list.add(mapped);
          }
        }
      }
      list.sort((a, b) => b.requestedAtUtc.compareTo(a.requestedAtUtc));
      return list;
    });
  }

  @override
  Future<Result<DeviceRequest>> submitRequest({
    required String requestId,
    required String userId,
    required String deviceId,
    required String gatewayId,
    required String productId,
    required ActivationChannel channel,
    String? contactPhoneE164,
    String? deviceLabel,
  }) async {
    final reqRes = Validators.identifier(requestId, fieldName: 'request_id');
    if (reqRes.isFailure) return Err<DeviceRequest>(reqRes.failureOrNull!);

    final devRes = Validators.identifier(deviceId, fieldName: 'device_id');
    if (devRes.isFailure) return Err<DeviceRequest>(devRes.failureOrNull!);

    final gwRes = Validators.identifier(gatewayId, fieldName: 'gateway_id');
    if (gwRes.isFailure) return Err<DeviceRequest>(gwRes.failureOrNull!);

    final prodRes = Validators.requiredText(
      productId,
      fieldName: 'product_id',
      maxLength: 64,
    );
    if (prodRes.isFailure) return Err<DeviceRequest>(prodRes.failureOrNull!);

    String? normalizedPhone;
    if (contactPhoneE164 != null && contactPhoneE164.trim().isNotEmpty) {
      final phoneRes = Validators.phoneNumber(contactPhoneE164);
      if (phoneRes.isFailure)
        return Err<DeviceRequest>(phoneRes.failureOrNull!);
      normalizedPhone = phoneRes.dataOrNull;
    }

    final safeReqId = reqRes.dataOrNull!;
    final safeDevId = devRes.dataOrNull!;
    final safeGwId = gwRes.dataOrNull!;
    final safeProd = prodRes.dataOrNull!;
    final safeLabel = deviceLabel?.trim();
    final nowUtc = _clock.nowUtc();

    final payload = <String, Object?>{
      'request_id': safeReqId,
      'user_id': userId,
      'device_id': safeDevId,
      'gateway_id': safeGwId,
      'product_id': safeProd,
      'activation_channel': channel.toWire(),
      'status': DeviceRequestStatus.pending.toWire(),
      'requested_at': ServerValue.timestamp,
      if (normalizedPhone != null) 'contact_phone': normalizedPhone,
      if (safeLabel != null && safeLabel.isNotEmpty)
        'device_label': safeLabel.length > 80
            ? safeLabel.substring(0, 80)
            : safeLabel,
    };

    try {
      await _database.ref('device_requests/$safeReqId').set(payload);
      _logger.info(
        'Device activation request submitted',
        tag: 'Activation',
        metadata: <String, Object?>{
          'request_id': safeReqId,
          'channel': channel.toWire(),
        },
      );
      return Success<DeviceRequest>(
        DeviceRequest(
          requestId: safeReqId,
          userId: userId,
          deviceId: safeDevId,
          gatewayId: safeGwId,
          productId: safeProd,
          contactPhone: normalizedPhone,
          activationChannel: channel,
          deviceLabel: safeLabel,
          status: DeviceRequestStatus.pending,
          requestedAtUtc: nowUtc,
        ),
      );
    } on FirebaseException catch (e) {
      return Err<DeviceRequest>(
        ForbiddenFailure(
          code: e.code,
          message: 'Submitting activation request failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<DeviceRequest>(
        UnexpectedFailure(
          code: 'activation_submit_failed',
          message: 'Unable to submit activation request.',
          cause: e,
        ),
      );
    }
  }
}
