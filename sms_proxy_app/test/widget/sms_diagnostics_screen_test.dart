import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/app/localization/app_localizations.dart';
import 'package:sms_proxy_app/src/core/errors/failures.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/core/platform/sms_platform_contract.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/domain/repositories/firebase_diagnostics_repository.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/presentation/providers/sms_delivery_providers.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/presentation/screens/sms_diagnostics_screen.dart';

final class _FakePlatformClient implements NativeSmsPlatformClient {
  _FakePlatformClient({
    this.sendSmsGranted = false,
    this.simState = SimCardState.absent,
  });

  final bool sendSmsGranted;
  final SimCardState simState;
  void Function(DispatchLedgerEntry entry)? _listener;
  int sendSmsCalls = 0;
  String? lastDestination;

  @override
  Future<Result<SmsPermissionStatus>> getPermissionStatus() async =>
      Success<SmsPermissionStatus>(
        SmsPermissionStatus(
          sendSmsGranted: sendSmsGranted,
          postNotificationsGranted: sendSmsGranted,
        ),
      );

  @override
  Future<Result<SmsPermissionStatus>> requestPermissions() =>
      getPermissionStatus();

  @override
  Future<Result<SimCardState>> getSimState() async =>
      Success<SimCardState>(simState);

  @override
  Future<Result<bool>> isNetworkConnected() async => const Success<bool>(false);

  @override
  Future<Result<bool>> startGatewayService() async =>
      const Success<bool>(false);

  @override
  Future<Result<bool>> stopGatewayService() async => const Success<bool>(true);

  @override
  Future<Result<bool>> isGatewayServiceRunning() async =>
      const Success<bool>(false);

  @override
  Future<Result<SmsHandoffReceipt>> sendSms({
    required String requestId,
    required String claimToken,
    required String destinationPhone,
    required String messageBody,
  }) async {
    sendSmsCalls += 1;
    lastDestination = destinationPhone;
    return Success<SmsHandoffReceipt>(
      SmsHandoffReceipt(requestId: requestId, accepted: true, totalParts: 1),
    );
  }

  void emitCallback(String requestId, DispatchLedgerState state) {
    _listener?.call(
      DispatchLedgerEntry(
        requestId: requestId,
        state: state,
        sentResultCode: -1,
        updatedAtUtc: DateTime.utc(2026, 12, 26),
        pendingSync: true,
      ),
    );
  }

  @override
  Future<Result<List<DispatchLedgerEntry>>> getPendingDispatchResults() async =>
      const Success<List<DispatchLedgerEntry>>(<DispatchLedgerEntry>[]);

  @override
  Future<Result<List<DispatchLedgerEntry>>> getAllDispatchEntries() async =>
      Success<List<DispatchLedgerEntry>>(<DispatchLedgerEntry>[
        DispatchLedgerEntry(
          requestId: 'req_00000001',
          state: DispatchLedgerState.ambiguousNoAutoRetry,
          errorCode: SmsMethodChannelConstants.ambiguousFailureReason,
          updatedAtUtc: DateTime.utc(2026, 12, 26),
          pendingSync: true,
        ),
      ]);

  @override
  Future<Result<int>> reconcileInterruptedDispatches() async =>
      const Success<int>(1);

  @override
  Future<Result<bool>> acknowledgeSyncedResult(String requestId) async =>
      const Success<bool>(true);

  @override
  void setDispatchResultListener(
    void Function(DispatchLedgerEntry entry)? listener,
  ) {
    _listener = listener;
  }
}

final class _FakeFirebaseDiagnosticsRepo
    implements FirebaseDiagnosticsRepository {
  _FakeFirebaseDiagnosticsRepo({this.connected = true, this.failRead = false});

  final bool connected;
  final bool failRead;
  String? _uid;
  int signOutCalls = 0;

  @override
  Stream<bool> watchConnected() => Stream<bool>.value(connected);

  @override
  String? get currentUid => _uid;

  @override
  Future<Result<String>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    _uid = 'admin_uid_123';
    return const Success<String>('admin_uid_123');
  }

  @override
  Future<Result<AdminCheckResult>> readAdministratorRecord(String uid) async {
    if (failRead) {
      return const Err<AdminCheckResult>(
        ForbiddenFailure(code: 'permission-denied', message: 'Denied'),
      );
    }
    return const Success<AdminCheckResult>(
      AdminCheckResult(
        uid: 'admin_uid_123',
        exists: true,
        active: true,
        role: 'admin',
      ),
    );
  }

  @override
  Future<Result<void>> signOut() async {
    signOutCalls += 1;
    _uid = null;
    return const Success<void>(null);
  }
}

Widget _wrapWithOverrides({
  required FirebaseDiagnosticsRepository firebaseRepo,
  _FakePlatformClient? platformClient,
}) {
  return ProviderScope(
    overrides: [
      nativeSmsPlatformClientProvider.overrideWithValue(
        platformClient ?? _FakePlatformClient(),
      ),
      firebaseDiagnosticsRepositoryProvider.overrideWithValue(firebaseRepo),
    ],
    child: const MaterialApp(
      locale: Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: SmsDiagnosticsScreen(),
    ),
  );
}

void main() {
  testWidgets(
    'SmsDiagnosticsScreen renders Arabic RTL, specialUse, denied/no-SIM, and .info/connected',
    (tester) async {
      final fbRepo = _FakeFirebaseDiagnosticsRepo(connected: true);
      await tester.pumpWidget(_wrapWithOverrides(firebaseRepo: fbRepo));
      await tester.pumpAndSettle();

      expect(find.text('تشخيص بوابة SMS'), findsOneWidget);
      expect(find.text('اختبار الاتصال الحي بـ Firebase'), findsOneWidget);
      expect(find.text('.info/connected'), findsOneWidget);
      expect(find.text('متصل'), findsOneWidget);
      expect(find.text('Debug فقط'), findsNWidgets(2));
      expect(
        Directionality.of(tester.element(find.text('تشخيص بوابة SMS'))),
        TextDirection.rtl,
      );

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('لا توجد شريحة'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('لا توجد شريحة'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('specialUse'),
        200,
        scrollable: scrollable,
      );
      expect(find.text('specialUse'), findsOneWidget);
    },
  );

  testWidgets(
    'debug Firebase card signs in, verifies administrators/{uid}, and signs out',
    (tester) async {
      final fbRepo = _FakeFirebaseDiagnosticsRepo(connected: true);
      await tester.pumpWidget(_wrapWithOverrides(firebaseRepo: fbRepo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'بريد المشرف'),
        'admin@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'كلمة المرور'),
        'super-secret-typed-on-device',
      );
      await tester.tap(find.text('دخول وفحص صلاحية المشرف'));
      await tester.pumpAndSettle();

      expect(find.text('UID: admin_uid_123'), findsOneWidget);
      expect(find.text('نجاح (مشرف نشط)'), findsOneWidget);
      expect(find.text('administrators/admin_uid_123'), findsOneWidget);
      expect(find.text('super-secret-typed-on-device'), findsNothing);

      await tester.tap(find.text('تسجيل خروج'));
      await tester.pumpAndSettle();

      expect(fbRepo.signOutCalls, 1);
      expect(find.text('دخول وفحص صلاحية المشرف'), findsOneWidget);
    },
  );

  testWidgets(
    'debug Firebase card reports failure when reading administrators/{uid} is denied',
    (tester) async {
      final fbRepo = _FakeFirebaseDiagnosticsRepo(
        connected: false,
        failRead: true,
      );
      await tester.pumpWidget(_wrapWithOverrides(firebaseRepo: fbRepo));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'بريد المشرف'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'كلمة المرور'),
        'typed-pass',
      );
      await tester.tap(find.text('دخول وفحص صلاحية المشرف'));
      await tester.pumpAndSettle();

      expect(find.textContaining('permission-denied'), findsOneWidget);
    },
  );

  testWidgets(
    'debug single SMS test card requires explicit confirmation before invoking native sendSms',
    (tester) async {
      final platform = _FakePlatformClient(
        sendSmsGranted: true,
        simState: SimCardState.ready,
      );
      final fbRepo = _FakeFirebaseDiagnosticsRepo(connected: true);
      await tester.pumpWidget(
        _wrapWithOverrides(firebaseRepo: fbRepo, platformClient: platform),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      final phoneField = find.widgetWithText(TextField, 'رقم الاختبار (E.164)');
      await tester.scrollUntilVisible(phoneField, 200, scrollable: scrollable);
      await tester.ensureVisible(phoneField);
      await tester.pumpAndSettle();
      await tester.enterText(phoneField, '+967700000000');

      final sendBtn = find.text('إرسال رسالة اختبار واحدة');
      await tester.scrollUntilVisible(sendBtn, 200, scrollable: scrollable);
      await tester.ensureVisible(sendBtn);
      await tester.pumpAndSettle();
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog shown; native sendSms NOT called yet.
      expect(find.text('تأكيد إرسال SMS حقيقية'), findsOneWidget);
      expect(platform.sendSmsCalls, 0);

      await tester.tap(find.text('نعم، أرسل الآن'));
      await tester.pumpAndSettle();

      expect(platform.sendSmsCalls, 1);
      expect(platform.lastDestination, '+967700000000');
      expect(find.textContaining('بانتظار نتيجة sentIntent'), findsOneWidget);
    },
  );
}
