import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/app/localization/app_localizations.dart';
import 'package:sms_proxy_app/src/core/errors/failures.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/features/authentication/domain/entities/auth_session.dart';
import 'package:sms_proxy_app/src/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sms_proxy_app/src/features/authentication/presentation/providers/auth_providers.dart';
import 'package:sms_proxy_app/src/features/authentication/presentation/screens/sign_in_screen.dart';
import 'package:sms_proxy_app/src/features/gateway_management/domain/entities/gateway_info.dart';
import 'package:sms_proxy_app/src/features/gateway_management/domain/repositories/gateway_repository.dart';
import 'package:sms_proxy_app/src/features/gateway_management/presentation/providers/gateway_providers.dart';
import 'package:sms_proxy_app/src/features/gateway_management/presentation/screens/gateway_console_screen.dart';
import 'package:sms_proxy_app/src/features/sms_queue/domain/entities/sms_queue_item.dart';
import 'package:sms_proxy_app/src/features/sms_queue/presentation/providers/sms_queue_providers.dart';

final class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo({this.session, this.failSignIn = false});

  final AuthSession? session;
  final bool failSignIn;

  @override
  AuthSession? get currentSession => session;

  @override
  Stream<AuthSession?> watchSession() => Stream<AuthSession?>.value(session);

  @override
  Future<Result<AuthSession>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (failSignIn) {
      return const Err<AuthSession>(
        UnauthorizedFailure(code: 'invalid-credential', message: 'Invalid'),
      );
    }
    return const Success<AuthSession>(
      AuthSession(uid: 'admin_uid_001', isAdmin: true),
    );
  }

  @override
  Future<Result<void>> signOut() async => const Success<void>(null);
}

final class _FakeGatewayRepo implements GatewayRepository {
  _FakeGatewayRepo(this.gateways);
  final List<GatewayInfo> gateways;

  @override
  Stream<List<GatewayInfo>> watchGatewaysForOwner(String ownerUid) =>
      Stream<List<GatewayInfo>>.value(gateways);

  @override
  Future<Result<GatewayInfo>> registerGateway({
    required String gatewayId,
    required String ownerUid,
    required String phoneE164,
    required String name,
    int maxSmsPerMinute = 10,
  }) async => Success<GatewayInfo>(gateways.first);

  @override
  Future<Result<void>> updateHeartbeat({
    required String gatewayId,
    required bool online,
  }) async => const Success<void>(null);
}

Widget _wrap(Widget child, List<dynamic> overrides) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ),
  );
}

void main() {
  testWidgets('SignInScreen clears password and shows error code on failure', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const SignInScreen(), [
        authRepositoryProvider.overrideWithValue(
          _FakeAuthRepo(failSignIn: true),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'بريد المشرف'),
      'admin@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'كلمة المرور'),
      'typed-secret-pass',
    );
    await tester.tap(find.text('دخول'));
    await tester.pumpAndSettle();

    expect(find.text('typed-secret-pass'), findsNothing);
    expect(find.textContaining('invalid-credential'), findsOneWidget);
  });

  testWidgets(
    'GatewayConsoleScreen displays masked gateway phone and live queue counts',
    (tester) async {
      final now = DateTime.utc(2026, 12, 26);
      final gw = GatewayInfo(
        gatewayId: 'gateway_0001',
        ownerUid: 'admin_uid_001',
        name: 'Main Gateway',
        phoneE164: '+967771234567',
        status: GatewayStatus.active,
        online: true,
        maxSmsPerMinute: 10,
        createdAtUtc: now,
        updatedAtUtc: now,
      );

      final sampleItem = SmsQueueItem(
        requestId: 'req_00000001',
        userId: 'user_0000001',
        gatewayId: 'gateway_0001',
        deviceId: 'device_00001',
        licenseId: 'license_0001',
        destinationPhone: '+967770000099',
        messageBody: 'Secret message body',
        status: SmsQueueStatus.queued,
        processingAttempts: 0,
        createdAtUtc: now,
        updatedAtUtc: now,
      );

      await tester.pumpWidget(
        _wrap(const GatewayConsoleScreen(), [
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepo(
              session: const AuthSession(uid: 'admin_uid_001', isAdmin: true),
            ),
          ),
          gatewayRepositoryProvider.overrideWithValue(_FakeGatewayRepo([gw])),
          gatewaySmsQueueStreamProvider('gateway_0001').overrideWith(
            (ref) => Stream<List<SmsQueueItem>>.value([sampleItem]),
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('لوحة البوابة والطابور'), findsOneWidget);
      expect(find.text('Main Gateway'), findsOneWidget);
      expect(find.textContaining('****4567'), findsOneWidget);
      expect(find.textContaining('+967771234567'), findsNothing);
      expect(find.textContaining('Secret message body'), findsNothing);
      expect(find.text('queued: 1'), findsOneWidget);
      expect(find.text('مشرف'), findsOneWidget);
    },
  );
}
