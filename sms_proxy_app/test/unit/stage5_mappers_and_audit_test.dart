import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/features/audit_logs/domain/entities/audit_log_entry.dart';
import 'package:sms_proxy_app/src/features/gateway_management/data/models/gateway_mapper.dart';
import 'package:sms_proxy_app/src/features/gateway_management/domain/entities/gateway_info.dart';
import 'package:sms_proxy_app/src/features/sms_queue/data/models/sms_queue_mapper.dart';
import 'package:sms_proxy_app/src/features/sms_queue/domain/entities/sms_queue_item.dart';

void main() {
  group('SmsQueueMapper', () {
    test('maps full RTDB record including dispatch_started_at and sent_intent_result', () {
      final item = SmsQueueMapper.fromMap(<Object?, Object?>{
        'request_id': 'req_00000001',
        'user_id': 'user_0000001',
        'gateway_id': 'gateway_0001',
        'device_id': 'device_00001',
        'license_id': 'license_0001',
        'destination_phone': '+967770000099',
        'message_body': 'Test SMS',
        'status': 'processing',
        'claim_token': 'claim_123456',
        'claimed_at': 1700000001000,
        'dispatch_started_at': 1700000002000,
        'sent_intent_result': 'failed',
        'sent_result_code': 4,
        'processing_attempts': 1,
        'created_at': 1700000000000,
        'updated_at': 1700000003000,
        'failure_reason': 'RESULT_ERROR_NO_SERVICE',
      });

      expect(item, isNotNull);
      expect(item!.status, SmsQueueStatus.processing);
      expect(item.hasDispatchStarted, isTrue);
      expect(item.dispatchStartedAtUtc!.isUtc, isTrue);
      expect(item.sentIntentResult, SentIntentResult.failed);
      expect(item.sentResultCode, 4);
      expect(item.failureReason, 'RESULT_ERROR_NO_SERVICE');
    });

    test('returns null on missing required fields or unknown status', () {
      expect(SmsQueueMapper.fromMap(<Object?, Object?>{}), isNull);
      expect(
        SmsQueueMapper.fromMap(<Object?, Object?>{
          'request_id': 'req_00000001',
          'user_id': 'user_0000001',
          'gateway_id': 'gateway_0001',
          'device_id': 'device_00001',
          'license_id': 'license_0001',
          'destination_phone': '+967770000099',
          'message_body': 'Test SMS',
          'status': 'bogus_status',
          'processing_attempts': 0,
          'created_at': 1000,
          'updated_at': 1000,
        }),
        isNull,
      );
    });
  });

  group('GatewayMapper', () {
    test('maps valid active gateway record with UTC timestamps', () {
      final gw = GatewayMapper.fromMap(<Object?, Object?>{
        'gateway_id': 'gateway_0001',
        'owner_uid': 'admin_uid_001',
        'name': 'Main Gateway',
        'phone_e164': '+967770000001',
        'status': 'active',
        'online': true,
        'last_heartbeat_at': 1700000005000,
        'max_sms_per_minute': 15,
        'created_at': 1700000000000,
        'updated_at': 1700000005000,
      });

      expect(gw, isNotNull);
      expect(gw!.isActive, isTrue);
      expect(gw.online, isTrue);
      expect(gw.status, GatewayStatus.active);
      expect(gw.maxSmsPerMinute, 15);
      expect(gw.lastHeartbeatAtUtc!.isUtc, isTrue);
    });

    test('returns null on invalid gateway status', () {
      expect(
        GatewayMapper.fromMap(<Object?, Object?>{
          'gateway_id': 'gateway_0001',
          'owner_uid': 'admin_uid_001',
          'phone_e164': '+967770000001',
          'status': 'invalid',
          'max_sms_per_minute': 10,
          'created_at': 1000,
          'updated_at': 1000,
        }),
        isNull,
      );
    });
  });

  group('AuditLogEntry', () {
    test('produces strict PII-free payload matching RTDB rules', () {
      const entry = AuditLogEntry(
        logId: 'log_00000001',
        actorUid: 'admin_uid_001',
        eventType: 'sms_dispatch_ambiguous',
        targetType: AuditTargetType.smsQueue,
        targetId: 'req_00000001',
        outcome: AuditOutcome.failed,
        errorCode: 'dispatch_ambiguous_no_auto_retry',
      );

      final payload = entry.toRtdbPayload(createdAtToken: 'SERVER_TS');
      expect(payload.containsKey('message_body'), isFalse);
      expect(payload.containsKey('destination_phone'), isFalse);
      expect(payload['target_type'], 'sms_queue');
      expect(payload['outcome'], 'failed');
      expect(payload['created_at'], 'SERVER_TS');
      expect(payload['error_code'], 'dispatch_ambiguous_no_auto_retry');
    });
  });
}
