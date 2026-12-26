import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/clock.dart';
import '../../../audit_logs/domain/entities/audit_log_entry.dart';
import '../../../audit_logs/domain/repositories/audit_log_repository.dart';
import '../../../device_activation/data/models/device_request_mapper.dart';
import '../../../device_activation/domain/entities/device_request.dart';
import '../../../licensing/domain/entities/license_record.dart';
import '../../../licensing/domain/repositories/license_repository.dart';
import '../../domain/entities/approved_device.dart';
import '../../domain/repositories/device_approval_repository.dart';
import '../models/approved_device_mapper.dart';

/// Admin-only Firebase RTDB approval workflow.
///
/// Order on approval matches RTDB `.validate` dependencies:
/// 1. Issue `/licenses/{licenseId}` first.
/// 2. Write `/devices/{deviceId}` referencing `license_id`.
/// 3. Update `/device_requests/{requestId}` from `pending` -> `approved`.
/// 4. Append PII-free `audit_logs` record.
final class FirebaseDeviceApprovalRepository
    implements DeviceApprovalRepository {
  const FirebaseDeviceApprovalRepository({
    required this._database,
    required this._licenseRepository,
    required this._auditLogRepository,
    required this._clock,
  });

  final FirebaseDatabase _database;
  final LicenseRepository _licenseRepository;
  final AuditLogRepository _auditLogRepository;
  final Clock _clock;

  @override
  Stream<List<DeviceRequest>> watchAllRequests() {
    return _database.ref('device_requests').onValue.map((event) {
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
  Stream<List<ApprovedDevice>> watchAllDevices() {
    return _database.ref('devices').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) {
        return const <ApprovedDevice>[];
      }
      final list = <ApprovedDevice>[];
      for (final value in raw.values) {
        if (value is Map) {
          final mapped = ApprovedDeviceMapper.fromMap(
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
  Future<Result<ApprovedDevice>> approveRequest({
    required DeviceRequest request,
    required String adminUid,
    required String licenseId,
    required LicenseStatus licenseStatus,
    required Duration licenseDuration,
  }) async {
    if (request.status != DeviceRequestStatus.pending) {
      return const Err<ApprovedDevice>(
        ConflictFailure(
          code: 'request_not_pending',
          message: 'Only pending requests can be approved.',
        ),
      );
    }

    // 1. Issue license first so `/devices/{id}` validation rule finds it.
    final licRes = await _licenseRepository.issueLicense(
      licenseId: licenseId,
      userId: request.userId,
      deviceId: request.deviceId,
      productId: request.productId,
      adminUid: adminUid,
      status: licenseStatus,
      duration: licenseDuration,
    );
    if (licRes.isFailure) {
      return Err<ApprovedDevice>(licRes.failureOrNull!);
    }

    final nowUtc = _clock.nowUtc();
    try {
      // 2. Write approved device bound to owner, gateway, and license.
      await _database.ref('devices/${request.deviceId}').set(<String, Object?>{
        'device_id': request.deviceId,
        'owner_uid': request.userId,
        'gateway_id': request.gatewayId,
        'license_id': licenseId,
        if (request.deviceLabel != null && request.deviceLabel!.isNotEmpty)
          'device_label': request.deviceLabel,
        'approval_status': DeviceApprovalStatus.approved.toWire(),
        'approved_by': adminUid,
        'approved_at': ServerValue.timestamp,
        'created_at': ServerValue.timestamp,
        'updated_at': ServerValue.timestamp,
      });

      // 3. Transition request pending -> approved.
      await _database.ref('device_requests/${request.requestId}').update(
        <String, Object?>{
          'status': DeviceRequestStatus.approved.toWire(),
          'reviewed_by': adminUid,
          'reviewed_at': ServerValue.timestamp,
        },
      );

      // 4. Append PII-free audit record.
      await _auditLogRepository.append(
        AuditLogEntry(
          logId: _auditLogId('aud', nowUtc, request.requestId),
          actorUid: adminUid,
          eventType: 'device_request_approved',
          targetType: AuditTargetType.device,
          targetId: request.deviceId,
          outcome: AuditOutcome.success,
        ),
      );

      return Success<ApprovedDevice>(
        ApprovedDevice(
          deviceId: request.deviceId,
          ownerUid: request.userId,
          gatewayId: request.gatewayId,
          licenseId: licenseId,
          deviceLabel: request.deviceLabel,
          approvalStatus: DeviceApprovalStatus.approved,
          approvedBy: adminUid,
          approvedAtUtc: nowUtc,
          createdAtUtc: nowUtc,
          updatedAtUtc: nowUtc,
        ),
      );
    } on FirebaseException catch (e) {
      return Err<ApprovedDevice>(
        ForbiddenFailure(
          code: e.code,
          message: 'Approving device failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<ApprovedDevice>(
        UnexpectedFailure(
          code: 'device_approve_failed',
          message: 'Unable to approve device.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> rejectRequest({
    required DeviceRequest request,
    required String adminUid,
    required String reason,
  }) async {
    final safeReason = reason.trim().isEmpty
        ? 'rejected_by_admin'
        : (reason.trim().length > 240
              ? reason.trim().substring(0, 240)
              : reason.trim());
    final nowUtc = _clock.nowUtc();

    try {
      await _database.ref('device_requests/${request.requestId}').update(
        <String, Object?>{
          'status': DeviceRequestStatus.rejected.toWire(),
          'reviewed_by': adminUid,
          'reviewed_at': ServerValue.timestamp,
          'rejection_reason': safeReason,
        },
      );

      await _auditLogRepository.append(
        AuditLogEntry(
          logId: _auditLogId('rej', nowUtc, request.requestId),
          actorUid: adminUid,
          eventType: 'device_request_rejected',
          targetType: AuditTargetType.deviceRequest,
          targetId: request.requestId,
          outcome: AuditOutcome.success,
        ),
      );
      return const Success<void>(null);
    } on FirebaseException catch (e) {
      return Err<void>(
        ForbiddenFailure(
          code: e.code,
          message: 'Rejecting request failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<void>(
        UnexpectedFailure(
          code: 'request_reject_failed',
          message: 'Unable to reject request.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> revokeDevice({
    required String deviceId,
    required String adminUid,
  }) async {
    final nowUtc = _clock.nowUtc();
    try {
      await _database.ref('devices/$deviceId').update(<String, Object?>{
        'approval_status': DeviceApprovalStatus.revoked.toWire(),
        'updated_at': ServerValue.timestamp,
      });
      await _auditLogRepository.append(
        AuditLogEntry(
          logId: _auditLogId('rev', nowUtc, deviceId),
          actorUid: adminUid,
          eventType: 'device_revoked',
          targetType: AuditTargetType.device,
          targetId: deviceId,
          outcome: AuditOutcome.success,
        ),
      );
      return const Success<void>(null);
    } on FirebaseException catch (e) {
      return Err<void>(
        ForbiddenFailure(
          code: e.code,
          message: 'Revoking device failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<void>(
        UnexpectedFailure(
          code: 'device_revoke_failed',
          message: 'Unable to revoke device.',
          cause: e,
        ),
      );
    }
  }

  static String _auditLogId(String prefix, DateTime nowUtc, String entityId) {
    final sanitized = entityId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final raw = '${prefix}_${nowUtc.millisecondsSinceEpoch}_$sanitized';
    return raw.length <= 128 ? raw : raw.substring(0, 128);
  }
}
