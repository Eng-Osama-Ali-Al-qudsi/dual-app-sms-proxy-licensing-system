import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/platform/method_channel_sms_client.dart';
import '../../../../core/platform/sms_platform_contract.dart';
import '../../../sms_queue/data/repositories/platform_dispatch_ledger_repository.dart';
import '../../../sms_queue/domain/repositories/local_dispatch_ledger_repository.dart';
import '../../data/repositories/native_sms_delivery_repository.dart';
import '../../domain/repositories/sms_delivery_repository.dart';
import '../../domain/services/sms_rate_limiter.dart';

/// Singleton MethodChannel("com.sms_proxy/sms") client provider.
final nativeSmsPlatformClientProvider = Provider<NativeSmsPlatformClient>((
  ref,
) {
  final logger = ref.watch(appLoggerProvider);
  return MethodChannelSmsClient(logger: logger);
});

/// SMS delivery repository provider.
final smsDeliveryRepositoryProvider = Provider<SmsDeliveryRepository>((ref) {
  return NativeSmsDeliveryRepository(
    ref.watch(nativeSmsPlatformClientProvider),
  );
});

/// Local durable dispatch ledger repository provider.
final localDispatchLedgerRepositoryProvider =
    Provider<LocalDispatchLedgerRepository>((ref) {
      return PlatformDispatchLedgerRepository(
        ref.watch(nativeSmsPlatformClientProvider),
      );
    });

/// Per-gateway sliding-window rate limiter provider.
final smsRateLimiterProvider = Provider<SmsRateLimiter>((ref) {
  return SmsRateLimiter();
});

/// Immutable snapshot displayed on the SMS Proxy Diagnostics screen.
final class SmsDiagnosticsState {
  const SmsDiagnosticsState({
    required this.permissions,
    required this.simState,
    required this.networkConnected,
    required this.serviceRunning,
    required this.ledgerEntries,
    required this.reconciledCount,
  });

  final SmsPermissionStatus permissions;
  final SimCardState simState;
  final bool networkConnected;
  final bool serviceRunning;
  final List<DispatchLedgerEntry> ledgerEntries;
  final int reconciledCount;

  int get ambiguousCount => ledgerEntries
      .where((e) => e.state == DispatchLedgerState.ambiguousNoAutoRetry)
      .length;
}

/// Async controller managing local native SMS diagnostics and FGS toggle.
final class SmsDiagnosticsController
    extends AsyncNotifier<SmsDiagnosticsState> {
  @override
  Future<SmsDiagnosticsState> build() => _loadState();

  Future<SmsDiagnosticsState> _loadState({int reconciledCount = 0}) async {
    final delivery = ref.read(smsDeliveryRepositoryProvider);
    final ledger = ref.read(localDispatchLedgerRepositoryProvider);

    final permRes = await delivery.getPermissionStatus();
    final simRes = await delivery.getSimState();
    final netRes = await delivery.isNetworkConnected();
    final svcRes = await delivery.isGatewayServiceRunning();
    final entriesRes = await ledger.getAllEntries();

    return SmsDiagnosticsState(
      permissions:
          permRes.dataOrNull ??
          const SmsPermissionStatus(
            sendSmsGranted: false,
            postNotificationsGranted: false,
          ),
      simState: simRes.dataOrNull ?? SimCardState.unknown,
      networkConnected: netRes.dataOrNull ?? false,
      serviceRunning: svcRes.dataOrNull ?? false,
      ledgerEntries: entriesRes.dataOrNull ?? const <DispatchLedgerEntry>[],
      reconciledCount: reconciledCount,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading<SmsDiagnosticsState>();
    state = await AsyncValue.guard(() => _loadState());
  }

  Future<void> requestPermissions() async {
    final delivery = ref.read(smsDeliveryRepositoryProvider);
    await delivery.requestPermissions();
    state = await AsyncValue.guard(() => _loadState());
  }

  Future<String?> toggleGatewayService({required bool start}) async {
    final delivery = ref.read(smsDeliveryRepositoryProvider);
    final res = start
        ? await delivery.startGatewayService()
        : await delivery.stopGatewayService();
    state = await AsyncValue.guard(() => _loadState());
    return res.failureOrNull?.code;
  }

  Future<void> reconcileInterrupted() async {
    final ledger = ref.read(localDispatchLedgerRepositoryProvider);
    final res = await ledger.reconcileInterruptedDispatches();
    final count = res.dataOrNull ?? 0;
    state = await AsyncValue.guard(() => _loadState(reconciledCount: count));
  }
}

final smsDiagnosticsControllerProvider =
    AsyncNotifierProvider<SmsDiagnosticsController, SmsDiagnosticsState>(
      SmsDiagnosticsController.new,
    );
