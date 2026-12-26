/// Target resource types permitted by `firebase/firebase_rtdb_rules.json`.
enum AuditTargetType {
  user,
  gateway,
  deviceRequest,
  device,
  license,
  smsQueue,
  system;

  String toWire() => switch (this) {
    AuditTargetType.user => 'user',
    AuditTargetType.gateway => 'gateway',
    AuditTargetType.deviceRequest => 'device_request',
    AuditTargetType.device => 'device',
    AuditTargetType.license => 'license',
    AuditTargetType.smsQueue => 'sms_queue',
    AuditTargetType.system => 'system',
  };
}

/// Allowed outcomes for append-only `audit_logs`.
enum AuditOutcome {
  success,
  denied,
  failed;

  String toWire() => switch (this) {
    AuditOutcome.success => 'success',
    AuditOutcome.denied => 'denied',
    AuditOutcome.failed => 'failed',
  };
}

/// Strictly PII-free audit log entry (NEVER includes `message_body` or phones).
final class AuditLogEntry {
  const AuditLogEntry({
    required this.logId,
    required this.actorUid,
    required this.eventType,
    required this.targetType,
    required this.targetId,
    required this.outcome,
    this.errorCode,
  });

  final String logId;
  final String actorUid;
  final String eventType;
  final AuditTargetType targetType;
  final String targetId;
  final AuditOutcome outcome;
  final String? errorCode;

  /// Converts to a strict RTDB payload matching `$other: { ".validate": false }`.
  Map<String, Object?> toRtdbPayload({required Object createdAtToken}) {
    final map = <String, Object?>{
      'log_id': logId,
      'actor_uid': actorUid,
      'event_type': _clamp(eventType, 64),
      'target_type': targetType.toWire(),
      'target_id': _clamp(targetId, 128),
      'outcome': outcome.toWire(),
      'created_at': createdAtToken,
    };
    final err = errorCode?.trim();
    if (err != null && err.isNotEmpty) {
      map['error_code'] = _clamp(err, 64);
    }
    return map;
  }

  static String _clamp(String value, int maxLen) =>
      value.length <= maxLen ? value : value.substring(0, maxLen);
}
