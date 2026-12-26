import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/app/localization/app_localizations.dart';
import 'package:sms_proxy_app/src/core/constants/app_constants.dart';
import 'package:sms_proxy_app/src/core/di/core_providers.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/core/utils/clock.dart';
import 'package:sms_proxy_app/src/features/administrator/presentation/screens/admin_mode_screen.dart';
import 'package:sms_proxy_app/src/features/authentication/domain/entities/auth_session.dart';
import 'package:sms_proxy_app/src/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sms_proxy_app/src/features/authentication/presentation/providers/auth_providers.dart';
import 'package:sms_proxy_app/src/features/device_activation/domain/entities/device_request.dart';
import 'package:sms_proxy_app/src/features/device_activation/domain/repositories/device_activation_repository.dart';
import 'package:sms_proxy_app/src/features/device_activation/presentation/providers/device_activation_providers.dart';
import 'package:sms_proxy_app/src/features/device_activation/presentation/screens/device_activation_screen.dart';
import 'package:sms_proxy_app/src/features/device_approval/domain/entities/approved_device.dart';
import 'package:sms_proxy_app/src/features/device_approval/domain/repositories/device_approval_repository.dart';
import 'package:sms_proxy_app/src/features/device_approval/presentation/providers/device_approval_providers.dart';
import 'package:sms_proxy_app/src/features/licensing/domain/entities/license_record.dart';
import 'package:sms_proxy_app/src/features/licensing/domain/repositories/license_repository.dart';
import 'package:sms_proxy_app/src/features/licensing/presentation/providers/licensing_providers.dart';

final class _FixedClock implements Clock {
  const _FixedClock(this.now);
  final DateTime now;
  @override
  DateTime nowUtc() => now;
}

final class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this.session);
  final AuthSession? session;

  @override
  AuthSession? get currentSession => session;

  @override
  Stream<AuthSession?> watchSession() => Stream<AuthSession?>.value(session);

  @override
  Future<Result<AuthSession>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async => Success<AuthSession>(session!);

  @override
  Future<Result<void>> signOut() async => const Success<void>(null);
}

final class _FakeActivationRepo implements DeviceActivationRepository {
  _FakeActivationRepo(this.requests);
  final List<DeviceRequest> requests;
  DeviceRequest? lastSubmitted;

  @override
  Stream<List<DeviceRequest>> watchRequestsForUser(String userId) =>
      Stream<List<DeviceRequest>>.value(requests);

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
    final req = DeviceRequest(
      requestId: requestId,
      userId: userId,
      deviceId: deviceId,
      gatewayId: gatewayId,
      productId: productId,
      activationChannel: channel,
      contactPhone: contactPhoneE164,
      deviceLabel: deviceLabel,
      status: DeviceRequestStatus.pending,
      requestedAtUtc: DateTime.utc(2026, 12, 26),
    );
    lastSubmitted = req;
    return Success<DeviceRequest>(req);
  }
}

final class _FakeApprovalRepo implements DeviceApprovalRepository {
  _FakeApprovalRepo({required this.requests, required this.devices});
  final List<DeviceRequest> requests;
  final List<ApprovedDevice> devices;
  Duration? approvedDuration;
  LicenseStatus? approvedStatus;
  String? rejectedReason;
  String? revokedDeviceId;

  @override
  Stream<List<DeviceRequest>> watchAllRequests() =>
      Stream<List<DeviceRequest>>.value(requests);

  @override
  Stream<List<ApprovedDevice>> watchAllDevices() =>
      Stream<List<ApprovedDevice>>.value(devices);

  @override
  Future<Result<ApprovedDevice>> approveRequest({
    required DeviceRequest request,
    required String adminUid,
    required String licenseId,
    required LicenseStatus licenseStatus,
    required Duration licenseDuration,
  }) async {
    approvedDuration = licenseDuration;
    approvedStatus = licenseStatus;
    final now = DateTime.utc(2026, 12, 26);
    return Success<ApprovedDevice>(
      ApprovedDevice(
        deviceId: request.deviceId,
        ownerUid: request.userId,
        gatewayId: request.gatewayId,
        licenseId: licenseId,
        approvalStatus: DeviceApprovalStatus.approved,
        approvedBy: adminUid,
        approvedAtUtc: now,
        createdAtUtc: now,
        updatedAtUtc: now,
      ),
    );
  }

  @override
  Future<Result<void>> rejectRequest({
    required DeviceRequest request,
    required String adminUid,
    required String reason,
  }) async {
    rejectedReason = reason;
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> revokeDevice({
    required String deviceId,
    required String adminUid,
  }) async {
    revokedDeviceId = deviceId;
    return const Success<void>(null);
  }
}

final class _FakeLicenseRepo implements LicenseRepository {
  _FakeLicenseRepo(this.licenses);
  final List<LicenseRecord> licenses;
  LicenseStatus? updatedStatus;

  @override
  Stream<List<LicenseRecord>> watchAllLicenses() =>
      Stream<List<LicenseRecord>>.value(licenses);

  @override
  Future<Result<LicenseRecord>> issueLicense({
    required String licenseId,
    required String userId,
    required String deviceId,
    required String productId,
    required String adminUid,
    required LicenseStatus status,
    required Duration duration,
  }) async => Success<LicenseRecord>(licenses.first);

  @override
  Future<Result<LicenseRecord>> updateLicenseStatus({
    required String licenseId,
    required String adminUid,
    required LicenseStatus newStatus,
    DateTime? newExpiresAtUtc,
  }) async {
    updatedStatus = newStatus;
    return Success<LicenseRecord>(licenses.first);
  }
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
  final fixedNow = DateTime.utc(2026, 12, 26, 12);

  testWidgets(
    'DeviceActivationScreen submits pending request and shows WhatsApp honesty notice',
    (tester) async {
      final activationRepo = _FakeActivationRepo(const <DeviceRequest>[]);

      await tester.pumpWidget(
        _wrap(const DeviceActivationScreen(), [
          clockProvider.overrideWithValue(_FixedClock(fixedNow)),
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepo(
              const AuthSession(uid: 'user_0000001', isAdmin: false),
            ),
          ),
          deviceActivationRepositoryProvider.overrideWithValue(activationRepo),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'رقم واتساب المشرف E.164 (اختياري)'),
        '+967771234567',
      );
      final submitFinder = find.text('إرسال طلب التفعيل');
      await tester.scrollUntilVisible(
        submitFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(submitFinder);
      await tester.pumpAndSettle();
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      expect(activationRepo.lastSubmitted, isNotNull);
      expect(activationRepo.lastSubmitted!.status, DeviceRequestStatus.pending);
      expect(
        activationRepo.lastSubmitted!.activationChannel,
        ActivationChannel.whatsapp,
      );

      final handoffFinder = find.text('رابط تسليم عبر واتساب');
      await tester.scrollUntilVisible(
        handoffFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(handoffFinder);
      await tester.pumpAndSettle();
      expect(find.textContaining('https://wa.me/967771234567'), findsOneWidget);
      expect(find.textContaining('لا يثبت إرسال الرسالة'), findsOneWidget);
    },
  );

  testWidgets('AdminModeScreen denies non-admin session', (tester) async {
    await tester.pumpWidget(
      _wrap(const AdminModeScreen(), [
        authRepositoryProvider.overrideWithValue(
          _FakeAuthRepo(const AuthSession(uid: 'user_0000001', isAdmin: false)),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('غير مصرح بالوصول'), findsOneWidget);
    expect(find.textContaining('قواعد Firebase'), findsOneWidget);
  });

  testWidgets(
    'AdminModeScreen approves 30-day trial, revokes device, and suspends license',
    (tester) async {
      final pendingReq = DeviceRequest(
        requestId: 'req_00000001',
        userId: 'user_0000001',
        deviceId: 'dev_00000001',
        gatewayId: 'gateway_0001',
        productId: 'sms_proxy',
        status: DeviceRequestStatus.pending,
        requestedAtUtc: fixedNow,
      );
      final approvedDev = ApprovedDevice(
        deviceId: 'dev_00000002',
        ownerUid: 'user_0000001',
        gatewayId: 'gateway_0001',
        licenseId: 'lic_00000002',
        approvalStatus: DeviceApprovalStatus.approved,
        createdAtUtc: fixedNow,
        updatedAtUtc: fixedNow,
      );
      final lic = LicenseRecord(
        licenseId: 'lic_00000002',
        userId: 'user_0000001',
        deviceId: 'dev_00000002',
        productId: 'sms_proxy',
        status: LicenseStatus.trial,
        activatedAtUtc: fixedNow,
        expiresAtUtc: fixedNow.add(
          const Duration(days: AppConstants.trialLicenseDurationDays),
        ),
        revision: 1,
        updatedAtUtc: fixedNow,
      );

      final approvalRepo = _FakeApprovalRepo(
        requests: [pendingReq],
        devices: [approvedDev],
      );
      final licenseRepo = _FakeLicenseRepo([lic]);

      await tester.pumpWidget(
        _wrap(const AdminModeScreen(), [
          clockProvider.overrideWithValue(_FixedClock(fixedNow)),
          authRepositoryProvider.overrideWithValue(
            _FakeAuthRepo(
              const AuthSession(uid: 'admin_uid_001', isAdmin: true),
            ),
          ),
          deviceApprovalRepositoryProvider.overrideWithValue(approvalRepo),
          licenseRepositoryProvider.overrideWithValue(licenseRepo),
        ]),
      );
      await tester.pumpAndSettle();

      // Tab 1: Approve pending request with 30-day trial
      expect(find.text('req_00000001'), findsOneWidget);
      await tester.tap(find.text('اعتماد (تجريبي 30 يوماً)'));
      await tester.pumpAndSettle();
      expect(approvalRepo.approvedStatus, LicenseStatus.trial);
      expect(
        approvalRepo.approvedDuration,
        const Duration(days: AppConstants.trialLicenseDurationDays),
      );

      // Tab 2: Revoke approved device
      await tester.tap(find.text('الأجهزة'));
      await tester.pumpAndSettle();
      expect(find.text('dev_00000002'), findsOneWidget);
      await tester.tap(find.text('سحب الاعتماد'));
      await tester.pumpAndSettle();
      expect(approvalRepo.revokedDeviceId, 'dev_00000002');

      // Tab 3: Suspend license
      await tester.tap(find.text('التراخيص'));
      await tester.pumpAndSettle();
      expect(find.text('lic_00000002'), findsOneWidget);
      await tester.tap(find.text('إيقاف مؤقت'));
      await tester.pumpAndSettle();
      expect(licenseRepo.updatedStatus, LicenseStatus.suspended);
    },
  );
}
