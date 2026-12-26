import '../errors/result.dart';

/// Exact channel name shared with Android Kotlin (`SmsMethodChannel.kt`).
abstract final class SmsMethodChannelConstants {
  static const String channelName = 'com.sms_proxy/sms';
  static const String ambiguousFailureReason =
      'dispatch_ambiguous_no_auto_retry';
}

/// Runtime permission snapshot returned by Android Kotlin.
final class SmsPermissionStatus {
  const SmsPermissionStatus({
    required this.sendSmsGranted,
    required this.postNotificationsGranted,
  });

  final bool sendSmsGranted;
  final bool postNotificationsGranted;

  bool get canRunGateway => sendSmsGranted;
}

/// SIM card readiness status reported by Android `TelephonyManager`.
enum SimCardState {
  ready,
  absent,
  locked,
  notReady,
  unknown;

  static SimCardState fromWire(String? raw) => switch (raw) {
    'ready' => SimCardState.ready,
    'absent' => SimCardState.absent,
    'locked' => SimCardState.locked,
    'not_ready' => SimCardState.notReady,
    _ => SimCardState.unknown,
  };
}

/// Local durable dispatch state stored synchronously in Kotlin SharedPreferences.
enum DispatchLedgerState {
  dispatchStarted,
  sentOk,
  sendFailedConfirmed,
  ambiguousNoAutoRetry;

  static DispatchLedgerState fromWire(String? raw) => switch (raw) {
    'dispatch_started' => DispatchLedgerState.dispatchStarted,
    'sent_ok' => DispatchLedgerState.sentOk,
    'send_failed_confirmed' => DispatchLedgerState.sendFailedConfirmed,
    'ambiguous_no_auto_retry' => DispatchLedgerState.ambiguousNoAutoRetry,
    _ => DispatchLedgerState.ambiguousNoAutoRetry,
  };
}

/// PII-free entry from the crash-safe local dispatch ledger.
final class DispatchLedgerEntry {
  const DispatchLedgerEntry({
    required this.requestId,
    required this.state,
    required this.updatedAtUtc,
    required this.pendingSync,
    this.sentResultCode,
    this.errorCode,
  });

  final String requestId;
  final DispatchLedgerState state;
  final int? sentResultCode;
  final String? errorCode;
  final DateTime updatedAtUtc;
  final bool pendingSync;
}

/// Outcome returned synchronously by Kotlin when handing off to `SmsManager`.
///
/// NOTE: [accepted] means Android accepted the request for radio handoff and
/// attached a `sentIntent`. Final `sent` status MUST wait for `sentIntent`
/// callback reporting [DispatchLedgerState.sentOk].
final class SmsHandoffReceipt {
  const SmsHandoffReceipt({
    required this.requestId,
    required this.accepted,
    required this.totalParts,
  });

  final String requestId;
  final bool accepted;
  final int totalParts;
}

/// Pure Dart interface abstracting the native Android SMS bridge.
abstract interface class NativeSmsPlatformClient {
  Future<Result<SmsPermissionStatus>> getPermissionStatus();
  Future<Result<SmsPermissionStatus>> requestPermissions();
  Future<Result<SimCardState>> getSimState();
  Future<Result<bool>> isNetworkConnected();
  Future<Result<bool>> startGatewayService();
  Future<Result<bool>> stopGatewayService();
  Future<Result<bool>> isGatewayServiceRunning();
  Future<Result<SmsHandoffReceipt>> sendSms({
    required String requestId,
    required String claimToken,
    required String destinationPhone,
    required String messageBody,
  });
  Future<Result<List<DispatchLedgerEntry>>> getPendingDispatchResults();
  Future<Result<List<DispatchLedgerEntry>>> getAllDispatchEntries();
  Future<Result<int>> reconcileInterruptedDispatches();
  Future<Result<bool>> acknowledgeSyncedResult(String requestId);
  void setDispatchResultListener(
    void Function(DispatchLedgerEntry entry)? listener,
  );
}
