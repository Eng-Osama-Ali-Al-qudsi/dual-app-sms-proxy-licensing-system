import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/license_record.dart';
import '../../domain/repositories/license_repository.dart';
import '../models/license_mapper.dart';

/// Firebase RTDB implementation enforcing monotonic `revision + 1` via `runTransaction`.
final class FirebaseLicenseRepository implements LicenseRepository {
  const FirebaseLicenseRepository({
    required this._database,
    required this._clock,
    required this._logger,
  });

  final FirebaseDatabase _database;
  final Clock _clock;
  final AppLogger _logger;

  @override
  Stream<List<LicenseRecord>> watchAllLicenses() {
    return _database.ref('licenses').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) {
        return const <LicenseRecord>[];
      }
      final list = <LicenseRecord>[];
      for (final value in raw.values) {
        if (value is Map) {
          final mapped = LicenseMapper.fromMap(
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
  Future<Result<LicenseRecord>> issueLicense({
    required String licenseId,
    required String userId,
    required String deviceId,
    required String productId,
    required String adminUid,
    required LicenseStatus status,
    required Duration duration,
  }) async {
    final licIdRes = Validators.identifier(licenseId, fieldName: 'license_id');
    if (licIdRes.isFailure) return Err<LicenseRecord>(licIdRes.failureOrNull!);

    final devIdRes = Validators.identifier(deviceId, fieldName: 'device_id');
    if (devIdRes.isFailure) return Err<LicenseRecord>(devIdRes.failureOrNull!);

    final prodRes = Validators.requiredText(
      productId,
      fieldName: 'product_id',
      maxLength: 64,
    );
    if (prodRes.isFailure) return Err<LicenseRecord>(prodRes.failureOrNull!);

    if (duration.inMilliseconds <= 0) {
      return const Err<LicenseRecord>(
        ValidationFailure(
          code: 'invalid_duration',
          message: 'License duration must be positive.',
        ),
      );
    }

    final nowUtc = _clock.nowUtc();
    final expiresUtc = nowUtc.add(duration);
    final safeLicId = licIdRes.dataOrNull!;
    final safeDevId = devIdRes.dataOrNull!;
    final safeProd = prodRes.dataOrNull!;

    try {
      await _database.ref('licenses/$safeLicId').set(<String, Object?>{
        'license_id': safeLicId,
        'user_id': userId,
        'device_id': safeDevId,
        'product_id': safeProd,
        'status': status.toWire(),
        'activated_at': nowUtc.millisecondsSinceEpoch,
        'expires_at': expiresUtc.millisecondsSinceEpoch,
        'revision': 1,
        'updated_by': adminUid,
        'updated_at': ServerValue.timestamp,
      });

      _logger.info(
        'License issued',
        tag: 'Licensing',
        metadata: <String, Object?>{
          'license_id': safeLicId,
          'status': status.toWire(),
          'revision': 1,
        },
      );

      return Success<LicenseRecord>(
        LicenseRecord(
          licenseId: safeLicId,
          userId: userId,
          deviceId: safeDevId,
          productId: safeProd,
          status: status,
          activatedAtUtc: nowUtc,
          expiresAtUtc: expiresUtc,
          revision: 1,
          updatedBy: adminUid,
          updatedAtUtc: nowUtc,
        ),
      );
    } on FirebaseException catch (e) {
      return Err<LicenseRecord>(
        ForbiddenFailure(
          code: e.code,
          message: 'Issuing license failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<LicenseRecord>(
        UnexpectedFailure(
          code: 'license_issue_failed',
          message: 'Unable to issue license.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<LicenseRecord>> updateLicenseStatus({
    required String licenseId,
    required String adminUid,
    required LicenseStatus newStatus,
    DateTime? newExpiresAtUtc,
  }) async {
    try {
      final ref = _database.ref('licenses/$licenseId');
      final tx = await ref.runTransaction((Object? value) {
        if (value is! Map) {
          return Transaction.abort();
        }
        final current = <String, Object?>{
          for (final entry in value.entries) entry.key.toString(): entry.value,
        };
        final currentRev = current['revision'];
        final activatedMs = current['activated_at'];
        if (currentRev is! int || activatedMs is! int) {
          return Transaction.abort();
        }
        final nextExpiresMs = newExpiresAtUtc?.toUtc().millisecondsSinceEpoch;
        if (nextExpiresMs != null && nextExpiresMs <= activatedMs) {
          return Transaction.abort();
        }
        current['status'] = newStatus.toWire();
        current['revision'] = currentRev + 1;
        current['updated_by'] = adminUid;
        current['updated_at'] = ServerValue.timestamp;
        if (nextExpiresMs != null) {
          current['expires_at'] = nextExpiresMs;
        }
        return Transaction.success(current);
      });

      if (!tx.committed || tx.snapshot.value is! Map) {
        return const Err<LicenseRecord>(
          ConflictFailure(
            code: 'license_tx_aborted',
            message: 'License update transaction aborted.',
          ),
        );
      }
      final mapped = LicenseMapper.fromMap(
        Map<Object?, Object?>.from(tx.snapshot.value! as Map),
      );
      if (mapped == null) {
        return const Err<LicenseRecord>(
          UnexpectedFailure(
            code: 'invalid_license_record',
            message: 'Unable to parse updated license record.',
          ),
        );
      }
      return Success<LicenseRecord>(mapped);
    } on FirebaseException catch (e) {
      return Err<LicenseRecord>(
        ForbiddenFailure(
          code: e.code,
          message: 'Updating license failed (${e.code}).',
          cause: e,
        ),
      );
    } catch (e) {
      return Err<LicenseRecord>(
        UnexpectedFailure(
          code: 'license_update_failed',
          message: 'Unable to update license.',
          cause: e,
        ),
      );
    }
  }
}
