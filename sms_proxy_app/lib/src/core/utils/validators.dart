import '../errors/failures.dart';
import '../errors/result.dart';

/// Pure Dart input validators shared by domain use cases and form controllers.
///
/// Client-side validation improves UX only and never replaces server-side
/// Firebase Security Rules validation.
abstract final class Validators {
  static final RegExp _e164PhonePattern = RegExp(r'^\+[1-9]\d{6,14}$');
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _safeIdPattern = RegExp(r'^[A-Za-z0-9_-]{8,128}$');

  /// Validates that [value] is not empty after trimming whitespace.
  static Result<String> requiredText(
    String? value, {
    required String fieldName,
    int maxLength = 256,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return Err<String>(
        ValidationFailure(
          code: 'required_field',
          message: '$fieldName is required.',
        ),
      );
    }
    if (trimmed.length > maxLength) {
      return Err<String>(
        ValidationFailure(
          code: 'field_too_long',
          message: '$fieldName exceeds maximum length of $maxLength.',
        ),
      );
    }
    return Success<String>(trimmed);
  }

  /// Validates an international E.164 phone number (e.g., `+967771234567`).
  static Result<String> phoneNumber(String? value) {
    final normalized = (value ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
    if (!_e164PhonePattern.hasMatch(normalized)) {
      return const Err<String>(
        ValidationFailure(
          code: 'invalid_phone',
          message: 'Phone number must follow international E.164 format.',
        ),
      );
    }
    return Success<String>(normalized);
  }

  /// Validates an email address format.
  static Result<String> email(String? value) {
    final trimmed = value?.trim().toLowerCase() ?? '';
    if (!_emailPattern.hasMatch(trimmed)) {
      return const Err<String>(
        ValidationFailure(
          code: 'invalid_email',
          message: 'Email address format is invalid.',
        ),
      );
    }
    return Success<String>(trimmed);
  }

  /// Validates a safe request/device/gateway identifier.
  static Result<String> identifier(String? value, {String fieldName = 'id'}) {
    final trimmed = value?.trim() ?? '';
    if (!_safeIdPattern.hasMatch(trimmed)) {
      return Err<String>(
        ValidationFailure(
          code: 'invalid_identifier',
          message: '$fieldName contains invalid characters or length.',
        ),
      );
    }
    return Success<String>(trimmed);
  }
}
