import 'package:flutter/services.dart';

import '../errors/failures.dart';
import '../errors/result.dart';
import '../utils/app_logger.dart';
import 'sms_platform_contract.dart';

/// Concrete [NativeSmsPlatformClient] bound to `MethodChannel("com.sms_proxy/sms")`.
///
/// Never logs `message_body` or full phone numbers.
final class MethodChannelSmsClient implements NativeSmsPlatformClient {
  MethodChannelSmsClient({required this._logger, MethodChannel? channel})
    : _channel =
          channel ??
          const MethodChannel(SmsMethodChannelConstants.channelName) {
    _channel.setMethodCallHandler(_handleNativeCallback);
  }

  final AppLogger _logger;
  final MethodChannel _channel;
  void Function(DispatchLedgerEntry entry)? _dispatchResultListener;

  @override
  void setDispatchResultListener(
    void Function(DispatchLedgerEntry entry)? listener,
  ) {
    _dispatchResultListener = listener;
  }

  Future<void> _handleNativeCallback(MethodCall call) async {
    if (call.method != 'onDispatchResult') {
      return;
    }
    final args = call.arguments;
    if (args is! Map) {
      return;
    }
    final entry = _mapLedgerEntry(Map<Object?, Object?>.from(args));
    if (entry != null) {
      _dispatchResultListener?.call(entry);
    }
  }

  @override
  Future<Result<SmsPermissionStatus>> getPermissionStatus() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getPermissionStatus',
      );
      return Success<SmsPermissionStatus>(_mapPermissions(raw));
    } on PlatformException catch (e) {
      return Err<SmsPermissionStatus>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<SmsPermissionStatus>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'SMS native bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<SmsPermissionStatus>> requestPermissions() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'requestPermissions',
      );
      return Success<SmsPermissionStatus>(_mapPermissions(raw));
    } on PlatformException catch (e) {
      return Err<SmsPermissionStatus>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<SmsPermissionStatus>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'SMS native bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<SimCardState>> getSimState() async {
    try {
      final raw = await _channel.invokeMethod<String>('getSimState');
      return Success<SimCardState>(SimCardState.fromWire(raw));
    } on PlatformException catch (e) {
      return Err<SimCardState>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<SimCardState>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'SMS native bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<bool>> isNetworkConnected() async {
    try {
      final raw = await _channel.invokeMethod<bool>('isNetworkConnected');
      return Success<bool>(raw ?? false);
    } on PlatformException catch (e) {
      return Err<bool>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<bool>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Network bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<bool>> startGatewayService() async {
    try {
      final raw = await _channel.invokeMethod<bool>('startGatewayService');
      return Success<bool>(raw ?? false);
    } on PlatformException catch (e) {
      return Err<bool>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<bool>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Gateway foreground service is unavailable.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<bool>> stopGatewayService() async {
    try {
      final raw = await _channel.invokeMethod<bool>('stopGatewayService');
      return Success<bool>(raw ?? false);
    } on PlatformException catch (e) {
      return Err<bool>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<bool>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Gateway foreground service is unavailable.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<bool>> isGatewayServiceRunning() async {
    try {
      final raw = await _channel.invokeMethod<bool>('isGatewayServiceRunning');
      return Success<bool>(raw ?? false);
    } on PlatformException catch (e) {
      return Err<bool>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<bool>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Gateway foreground service is unavailable.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<SmsHandoffReceipt>> sendSms({
    required String requestId,
    required String claimToken,
    required String destinationPhone,
    required String messageBody,
  }) async {
    _logger.info(
      'Invoking native sendSms',
      tag: 'SmsChannel',
      metadata: <String, Object?>{
        'request_id': requestId,
        'destination_phone': destinationPhone,
      },
    );
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'sendSms',
        <String, Object?>{
          'request_id': requestId,
          'claim_token': claimToken,
          'destination_phone': destinationPhone,
          'message_body': messageBody,
        },
      );
      final accepted = raw?['accepted'] == true;
      final parts = raw?['total_parts'] is int ? raw!['total_parts'] as int : 1;
      return Success<SmsHandoffReceipt>(
        SmsHandoffReceipt(
          requestId: requestId,
          accepted: accepted,
          totalParts: parts,
        ),
      );
    } on PlatformException catch (e) {
      return Err<SmsHandoffReceipt>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<SmsHandoffReceipt>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'SMS native bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<List<DispatchLedgerEntry>>> getPendingDispatchResults() async {
    return _fetchEntries('getPendingDispatchResults');
  }

  @override
  Future<Result<List<DispatchLedgerEntry>>> getAllDispatchEntries() async {
    return _fetchEntries('getAllDispatchEntries');
  }

  Future<Result<List<DispatchLedgerEntry>>> _fetchEntries(String method) async {
    try {
      final rawList = await _channel.invokeListMethod<Object?>(method);
      final entries = <DispatchLedgerEntry>[];
      if (rawList != null) {
        for (final item in rawList) {
          if (item is Map) {
            final mapped = _mapLedgerEntry(Map<Object?, Object?>.from(item));
            if (mapped != null) {
              entries.add(mapped);
            }
          }
        }
      }
      return Success<List<DispatchLedgerEntry>>(entries);
    } on PlatformException catch (e) {
      return Err<List<DispatchLedgerEntry>>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<List<DispatchLedgerEntry>>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Dispatch ledger bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<int>> reconcileInterruptedDispatches() async {
    try {
      final count = await _channel.invokeMethod<int>(
        'reconcileInterruptedDispatches',
      );
      return Success<int>(count ?? 0);
    } on PlatformException catch (e) {
      return Err<int>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<int>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Dispatch ledger bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<bool>> acknowledgeSyncedResult(String requestId) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'acknowledgeSyncedResult',
        <String, Object?>{'request_id': requestId},
      );
      return Success<bool>(ok ?? false);
    } on PlatformException catch (e) {
      return Err<bool>(_mapPlatformException(e));
    } on MissingPluginException catch (e) {
      return Err<bool>(
        PlatformFailure(
          code: 'plugin_missing',
          message: 'Dispatch ledger bridge is unavailable on this platform.',
          cause: e,
        ),
      );
    }
  }

  SmsPermissionStatus _mapPermissions(Map<String, dynamic>? raw) {
    return SmsPermissionStatus(
      sendSmsGranted: raw?['send_sms'] == true,
      postNotificationsGranted: raw?['post_notifications'] == true,
    );
  }

  DispatchLedgerEntry? _mapLedgerEntry(Map<Object?, Object?> raw) {
    final requestId = raw['request_id'];
    if (requestId is! String || requestId.isEmpty) {
      return null;
    }
    final stateRaw = raw['state'] is String ? raw['state']! as String : null;
    final codeRaw = raw['sent_result_code'] is int
        ? raw['sent_result_code']! as int
        : null;
    final errorRaw = raw['error_code'] is String
        ? raw['error_code']! as String
        : null;
    final updatedMs = raw['updated_at_ms'] is int
        ? raw['updated_at_ms']! as int
        : 0;
    final pendingSync = raw['pending_sync'] == true;

    return DispatchLedgerEntry(
      requestId: requestId,
      state: DispatchLedgerState.fromWire(stateRaw),
      sentResultCode: codeRaw,
      errorCode: errorRaw,
      updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(updatedMs, isUtc: true),
      pendingSync: pendingSync,
    );
  }

  Failure _mapPlatformException(PlatformException error) {
    final code = error.code;
    final msg = error.message ?? 'Native SMS operation failed.';
    return switch (code) {
      'invalid_arguments' => ValidationFailure(code: code, message: msg),
      'permission_denied' => ForbiddenFailure(code: code, message: msg),
      'duplicate_request' || 'dispatch_ambiguous_no_auto_retry' =>
        ConflictFailure(code: code, message: msg),
      'offline' => NetworkFailure(code: code, message: msg),
      _ => PlatformFailure(code: code, message: msg, cause: error),
    };
  }
}
