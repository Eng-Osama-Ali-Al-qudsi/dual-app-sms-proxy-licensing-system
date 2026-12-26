import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/core/errors/failures.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/core/security/sensitive_data_redactor.dart';
import 'package:sms_proxy_app/src/core/utils/app_logger.dart';
import 'package:sms_proxy_app/src/core/utils/clock.dart';
import 'package:sms_proxy_app/src/core/utils/validators.dart';
import 'package:sms_proxy_app/src/features/dashboard/data/repositories/local_foundation_status_repository.dart';
import 'package:sms_proxy_app/src/features/dashboard/domain/usecases/get_architecture_modules_usecase.dart';

void main() {
  group('Result', () {
    test('Success exposes value and maps cleanly', () {
      const Result<int> result = Success<int>(10);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.dataOrNull, 10);
      expect(result.failureOrNull, isNull);
      expect(result.map((v) => v * 2).dataOrNull, 20);
      expect(
        result.fold(onSuccess: (v) => 'ok:$v', onFailure: (f) => 'err'),
        'ok:10',
      );
    });

    test('Err exposes failure and preserves failure on map', () {
      const failure = ValidationFailure(message: 'Invalid');
      const Result<int> result = Err<int>(failure);

      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.dataOrNull, isNull);
      expect(result.failureOrNull, same(failure));
      expect(result.map((v) => v * 2).failureOrNull, same(failure));
      expect(
        result.fold(onSuccess: (v) => 'ok', onFailure: (f) => f.code),
        'validation_error',
      );
    });
  });

  group('Validators', () {
    test(
      'requiredText trims valid input and rejects empty/oversized input',
      () {
        expect(
          Validators.requiredText('  hello  ', fieldName: 'Name').dataOrNull,
          'hello',
        );
        expect(
          Validators.requiredText('   ', fieldName: 'Name').isFailure,
          isTrue,
        );
        expect(
          Validators.requiredText(
            'abcdef',
            fieldName: 'Code',
            maxLength: 5,
          ).failureOrNull?.code,
          'field_too_long',
        );
      },
    );

    test('phoneNumber normalizes valid E.164 and rejects invalid strings', () {
      expect(
        Validators.phoneNumber('+967 771-234-567').dataOrNull,
        '+967771234567',
      );
      expect(Validators.phoneNumber('0771234567').isFailure, isTrue);
      expect(Validators.phoneNumber('+01234567').isFailure, isTrue);
      expect(Validators.phoneNumber('abc').isFailure, isTrue);
    });

    test('email lowercases valid address and rejects invalid address', () {
      expect(
        Validators.email(' User@Example.com ').dataOrNull,
        'user@example.com',
      );
      expect(Validators.email('not-an-email').isFailure, isTrue);
    });

    test('identifier validates length and character set', () {
      expect(Validators.identifier('req_12345678').dataOrNull, 'req_12345678');
      expect(Validators.identifier('short').isFailure, isTrue);
      expect(Validators.identifier('bad/path/id').isFailure, isTrue);
    });
  });

  group('SensitiveDataRedactor & SafeAppLogger', () {
    test('masks phones, emails, tokens, passwords, and message bodies', () {
      expect(SensitiveDataRedactor.maskPhone('+967771234567'), '****4567');
      expect(SensitiveDataRedactor.maskPhone('123'), '****');
      expect(
        SensitiveDataRedactor.maskEmail('admin@example.com'),
        'a***@example.com',
      );

      final redacted = SensitiveDataRedactor.redactMap(<String, Object?>{
        'password': 'secret-value',
        'message_body': 'Your OTP is 1234',
        'destination_phone': '+967771234567',
        'user_email': 'owner@domain.org',
        'authHeader': 'Bearer abc.def.ghi',
        'request_id': 'req_12345678',
      });

      expect(redacted['password'], '[REDACTED]');
      expect(redacted['message_body'], '[REDACTED]');
      expect(redacted['destination_phone'], '****4567');
      expect(redacted['user_email'], 'o***@domain.org');
      expect(redacted['authHeader'], 'Bearer [REDACTED]');
      expect(redacted['request_id'], 'req_12345678');
    });

    test('SafeAppLogger filters by level and redacts metadata', () {
      final emitted = <String>[];
      final logger = SafeAppLogger(
        minLevel: LogLevel.info,
        onEmit: emitted.add,
      );

      logger.debug('hidden message');
      logger.info(
        'queued',
        tag: 'Queue',
        metadata: <String, Object?>{
          'message_body': 'private sms text',
          'phone': '+967770001122',
        },
      );

      expect(emitted, hasLength(1));
      expect(emitted.single, contains('[INFO][Queue] queued'));
      expect(emitted.single, isNot(contains('private sms text')));
      expect(emitted.single, contains('[REDACTED]'));
      expect(emitted.single, contains('****1122'));
    });
  });

  group('Clock & Architecture Modules', () {
    test('SystemUtcClock returns UTC DateTime', () {
      const clock = SystemUtcClock();
      expect(clock.nowUtc().isUtc, isTrue);
    });

    test('GetArchitectureModulesUseCase returns canonical modules only', () {
      const repo = LocalFoundationStatusRepository();
      const useCase = GetArchitectureModulesUseCase(repo);

      final result = useCase();
      expect(result.isSuccess, isTrue);

      final ids = result.dataOrNull!.map((m) => m.id).toSet();
      expect(ids, hasLength(10));
      expect(
        ids,
        containsAll(<String>[
          'authentication',
          'device_activation',
          'device_approval',
          'gateway_management',
          'sms_queue',
          'sms_delivery',
          'licensing',
          'administrator',
          'audit_logs',
          'dashboard',
        ]),
      );
      expect(ids, isNot(contains('auth')));
      expect(ids, isNot(contains('activation')));
      expect(ids, isNot(contains('admin')));
      expect(ids, isNot(contains('sms_gateway')));
    });
  });
}
