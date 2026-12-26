import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/core/constants/app_constants.dart';
import 'package:sms_proxy_app/src/features/device_activation/data/models/device_request_mapper.dart';
import 'package:sms_proxy_app/src/features/device_activation/domain/entities/device_request.dart';
import 'package:sms_proxy_app/src/features/device_activation/domain/services/whatsapp_activation_uri_builder.dart';
import 'package:sms_proxy_app/src/features/device_approval/data/models/approved_device_mapper.dart';
import 'package:sms_proxy_app/src/features/device_approval/domain/entities/approved_device.dart';
import 'package:sms_proxy_app/src/features/licensing/data/models/license_mapper.dart';
import 'package:sms_proxy_app/src/features/licensing/domain/entities/license_record.dart';

void main() {
  group('LicenseRecord', () {
    final start = DateTime.utc(2026, 12, 1);
    final end = start.add(
      const Duration(days: AppConstants.trialLicenseDurationDays),
    );

    LicenseRecord makeLicense(LicenseStatus status, {DateTime? expires}) {
      return LicenseRecord(
        licenseId: 'lic_00000001',
        userId: 'user_0000001',
        deviceId: 'dev_00000001',
        productId: 'sms_proxy',
        status: status,
        activatedAtUtc: start,
        expiresAtUtc: expires ?? end,
        revision: 1,
        updatedAtUtc: start,
      );
    }

    test('trial and active licenses are usable before expiry', () {
      final before = start.add(const Duration(days: 10));
      expect(makeLicense(LicenseStatus.trial).isUsableAt(before), isTrue);
      expect(makeLicense(LicenseStatus.active).isUsableAt(before), isTrue);
      expect(
        makeLicense(LicenseStatus.trial).effectiveStatusAt(before),
        LicenseStatus.trial,
      );
    });

    test('trial/active licenses report expired at or after expiry time', () {
      expect(makeLicense(LicenseStatus.trial).isUsableAt(end), isFalse);
      expect(
        makeLicense(LicenseStatus.trial).effectiveStatusAt(end),
        LicenseStatus.expired,
      );
      expect(
        makeLicense(LicenseStatus.active)
            .effectiveStatusAt(end.add(const Duration(seconds: 1))),
        LicenseStatus.expired,
      );
    });

    test('suspended, revoked, and expired licenses are never usable', () {
      final before = start.add(const Duration(days: 1));
      expect(makeLicense(LicenseStatus.suspended).isUsableAt(before), isFalse);
      expect(makeLicense(LicenseStatus.revoked).isUsableAt(before), isFalse);
      expect(makeLicense(LicenseStatus.expired).isUsableAt(before), isFalse);
    });
  });

  group('Stage 6 Mappers', () {
    final nowMs = DateTime.utc(2026, 12, 26).millisecondsSinceEpoch;
    final expMs = nowMs + const Duration(days: 30).inMilliseconds;

    test(
      'LicenseMapper parses valid record and rejects missing/bad status',
      () {
        final mapped = LicenseMapper.fromMap(<Object?, Object?>{
          'license_id': 'lic_00000001',
          'user_id': 'user_0000001',
          'device_id': 'dev_00000001',
          'product_id': 'sms_proxy',
          'status': 'trial',
          'activated_at': nowMs,
          'expires_at': expMs,
          'revision': 2,
          'updated_by': 'admin_uid_01',
          'updated_at': nowMs,
        });
        expect(mapped, isNotNull);
        expect(mapped!.status, LicenseStatus.trial);
        expect(mapped.revision, 2);
        expect(mapped.updatedBy, 'admin_uid_01');

        expect(
          LicenseMapper.fromMap(<Object?, Object?>{'license_id': 'only_id'}),
          isNull,
        );
        expect(
          LicenseMapper.fromMap(<Object?, Object?>{
            'license_id': 'lic_00000001',
            'user_id': 'user_0000001',
            'device_id': 'dev_00000001',
            'product_id': 'sms_proxy',
            'status': 'unknown_status',
            'activated_at': nowMs,
            'expires_at': expMs,
            'revision': 1,
            'updated_at': nowMs,
          }),
          isNull,
        );
      },
    );

    test('DeviceRequestMapper parses WhatsApp pending request safely', () {
      final mapped = DeviceRequestMapper.fromMap(<Object?, Object?>{
        'request_id': 'req_00000001',
        'user_id': 'user_0000001',
        'device_id': 'dev_00000001',
        'gateway_id': 'gateway_0001',
        'product_id': 'sms_proxy',
        'activation_channel': 'whatsapp',
        'contact_phone': '+967771234567',
        'status': 'pending',
        'requested_at': nowMs,
      });
      expect(mapped, isNotNull);
      expect(mapped!.activationChannel, ActivationChannel.whatsapp);
      expect(mapped.status, DeviceRequestStatus.pending);
      expect(mapped.reviewedBy, isNull);
    });

    test('ApprovedDeviceMapper parses approved and revoked records', () {
      final mapped = ApprovedDeviceMapper.fromMap(<Object?, Object?>{
        'device_id': 'dev_00000001',
        'owner_uid': 'user_0000001',
        'gateway_id': 'gateway_0001',
        'license_id': 'lic_00000001',
        'approval_status': 'approved',
        'approved_by': 'admin_uid_01',
        'approved_at': nowMs,
        'created_at': nowMs,
        'updated_at': nowMs,
      });
      expect(mapped, isNotNull);
      expect(mapped!.isApproved, isTrue);
      expect(mapped.licenseId, 'lic_00000001');

      final revoked = ApprovedDeviceMapper.fromMap(<Object?, Object?>{
        'device_id': 'dev_00000001',
        'owner_uid': 'user_0000001',
        'gateway_id': 'gateway_0001',
        'approval_status': 'revoked',
        'created_at': nowMs,
        'updated_at': nowMs,
      });
      expect(revoked, isNotNull);
      expect(revoked!.approvalStatus, DeviceApprovalStatus.revoked);
      expect(revoked.isApproved, isFalse);
    });
  });

  group('WhatsAppActivationUriBuilder', () {
    test('builds valid wa.me URI containing only request identifiers', () {
      final res = WhatsAppActivationUriBuilder.build(
        targetPhoneE164: '+967771234567',
        requestId: 'req_00000001',
        deviceId: 'dev_00000001',
        productId: 'sms_proxy',
      );
      expect(res.isSuccess, isTrue);
      final uri = res.dataOrNull!;
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/967771234567');
      final text = uri.queryParameters['text'] ?? '';
      expect(text, contains('req_00000001'));
      expect(text, contains('dev_00000001'));
      expect(text, contains('sms_proxy'));
      expect(text, isNot(contains('password')));
    });

    test('rejects invalid phone numbers and identifiers', () {
      expect(
        WhatsAppActivationUriBuilder.build(
          targetPhoneE164: '077123',
          requestId: 'req_00000001',
          deviceId: 'dev_00000001',
          productId: 'sms_proxy',
        ).isFailure,
        isTrue,
      );
      expect(
        WhatsAppActivationUriBuilder.build(
          targetPhoneE164: '+967771234567',
          requestId: 'bad',
          deviceId: 'dev_00000001',
          productId: 'sms_proxy',
        ).isFailure,
        isTrue,
      );
    });
  });
}
