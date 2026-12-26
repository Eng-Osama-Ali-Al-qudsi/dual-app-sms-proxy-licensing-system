import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/core/platform/method_channel_sms_client.dart';
import 'package:sms_proxy_app/src/core/platform/sms_platform_contract.dart';
import 'package:sms_proxy_app/src/core/utils/app_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(SmsMethodChannelConstants.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('maps native responses and redacts SMS logs', () async {
    final logs = <String>[];
    final logger = SafeAppLogger(onEmit: logs.add);
    final client = MethodChannelSmsClient(logger: logger);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          return switch (call.method) {
            'getPermissionStatus' => <String, bool>{
              'send_sms': true,
              'post_notifications': false,
            },
            'getSimState' => 'absent',
            'isNetworkConnected' => true,
            'sendSms' => <String, Object?>{
              'accepted': true,
              'request_id': 'req_00000001',
              'total_parts': 2,
            },
            'getAllDispatchEntries' => <Map<String, Object?>>[
              <String, Object?>{
                'request_id': 'req_00000001',
                'state': 'ambiguous_no_auto_retry',
                'error_code': 'dispatch_ambiguous_no_auto_retry',
                'updated_at_ms': 1700000000000,
                'pending_sync': true,
              },
            ],
            _ => null,
          };
        });

    final perms = await client.getPermissionStatus();
    expect(perms.dataOrNull?.sendSmsGranted, isTrue);
    expect(perms.dataOrNull?.postNotificationsGranted, isFalse);

    final sim = await client.getSimState();
    expect(sim.dataOrNull, SimCardState.absent);

    final online = await client.isNetworkConnected();
    expect(online.dataOrNull, isTrue);

    final send = await client.sendSms(
      requestId: 'req_00000001',
      claimToken: 'claim_123456',
      destinationPhone: '+967771234567',
      messageBody: 'TOP_SECRET_SMS_BODY',
    );
    expect(send.dataOrNull?.accepted, isTrue);
    expect(send.dataOrNull?.totalParts, 2);

    // Confirm sensitive data never appears in logs.
    expect(logs.join('\n'), isNot(contains('TOP_SECRET_SMS_BODY')));
    expect(logs.join('\n'), isNot(contains('+967771234567')));
    expect(logs.join('\n'), contains('****4567'));

    final entries = await client.getAllDispatchEntries();
    expect(entries.dataOrNull, hasLength(1));
    expect(
      entries.dataOrNull!.single.state,
      DispatchLedgerState.ambiguousNoAutoRetry,
    );
  });

  test(
    'maps PlatformException error codes to typed Failure subtypes',
    () async {
      final client = MethodChannelSmsClient(
        logger: SafeAppLogger(onEmit: (_) {}),
      );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(
              code: 'dispatch_ambiguous_no_auto_retry',
              message: 'Blocked duplicate send.',
            );
          });

      final res = await client.sendSms(
        requestId: 'req_00000001',
        claimToken: 'claim_123456',
        destinationPhone: '+967771234567',
        messageBody: 'Hello',
      );
      expect(res.isFailure, isTrue);
      expect(res.failureOrNull?.code, 'dispatch_ambiguous_no_auto_retry');
    },
  );
}
