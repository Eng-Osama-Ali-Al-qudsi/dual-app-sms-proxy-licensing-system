/// Masks PII, credentials, and SMS content before writing diagnostic logs.
abstract final class SensitiveDataRedactor {
  static final RegExp _bearerTokenPattern = RegExp(
    r'(Bearer\s+)[A-Za-z0-9._\-]+',
    caseSensitive: false,
  );

  /// Masks a phone number while keeping only minimal suffix context.
  static String maskPhone(String phone) {
    final cleaned = phone.trim();
    if (cleaned.length <= 4) {
      return '****';
    }
    final suffix = cleaned.substring(cleaned.length - 4);
    return '****$suffix';
  }

  /// Masks an email address local-part while retaining the domain.
  static String maskEmail(String email) {
    final parts = email.trim().split('@');
    if (parts.length != 2 || parts.first.isEmpty) {
      return '***';
    }
    final firstChar = parts.first[0];
    return '$firstChar***@${parts.last}';
  }

  /// Replaces sensitive key values in structured log metadata maps.
  static Map<String, Object?> redactMap(Map<String, Object?> metadata) {
    final sanitized = <String, Object?>{};
    for (final entry in metadata.entries) {
      final keyLower = entry.key.toLowerCase();
      if (_isForbiddenKey(keyLower)) {
        sanitized[entry.key] = '[REDACTED]';
      } else if (keyLower.contains('phone') && entry.value is String) {
        sanitized[entry.key] = maskPhone(entry.value! as String);
      } else if (keyLower.contains('email') && entry.value is String) {
        sanitized[entry.key] = maskEmail(entry.value! as String);
      } else if (entry.value is String) {
        sanitized[entry.key] = (entry.value! as String).replaceAllMapped(
          _bearerTokenPattern,
          (match) => '${match.group(1)}[REDACTED]',
        );
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  static bool _isForbiddenKey(String keyLower) {
    return keyLower.contains('password') ||
        keyLower.contains('token') ||
        keyLower.contains('secret') ||
        keyLower.contains('apikey') ||
        keyLower.contains('api_key') ||
        keyLower.contains('message_body') ||
        keyLower.contains('messagebody') ||
        keyLower.contains('sms_body') ||
        keyLower.contains('otp');
  }
}
