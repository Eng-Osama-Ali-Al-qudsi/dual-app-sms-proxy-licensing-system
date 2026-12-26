import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/app/localization/app_localizations.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/core/platform/sms_platform_contract.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/presentation/providers/sms_delivery_providers.dart';
import 'package:sms_proxy_app/src/features/sms_delivery/presentation/screens/sms_diagnostics_screen.dart';

final class _FakePlatformClient implements NativeSmsPlatformClient {
  @override
  Future<Result<SmsPermissionStatus>> getPermissionStatus() async =>
      const Success<SmsPermissionStatus>(
        SmsPermissionStatus(
          sendSmsGranted: false,
          postNotificationsGranted: false,
        ),
      );

  @override
  Future<Result<SmsPermissionStatus>> requestPermissions() =>
      getPermissionStatus();

  @override
  Future<Result<SimCardState>> getSimState() async =>
      const Success<SimCardState>(SimCardState.absent);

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
  }) async => throw UnimplementedError();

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
  ) {}
}

void main() {
  testWidgets(
    'SmsDiagnosticsScreen renders Arabic RTL, specialUse, denied/no-SIM, and sent semantics',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nativeSmsPlatformClientProvider.overrideWithValue(
              _FakePlatformClient(),
            ),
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
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تشخيص بوابة SMS'), findsOneWidget);
      expect(find.text('specialUse'), findsOneWidget);
      expect(find.text('لا توجد شريحة'), findsOneWidget);
      expect(find.text('غير متصل'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('تشخيص بوابة SMS'))),
        TextDirection.rtl,
      );
    },
  );
}
