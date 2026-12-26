/// License lifecycle statuses matching `firebase/firebase_rtdb_rules.json`.
enum LicenseStatus {
  trial,
  active,
  expired,
  suspended,
  revoked;

  String toWire() => name;

  static LicenseStatus fromWire(String raw) => switch (raw) {
    'trial' => LicenseStatus.trial,
    'active' => LicenseStatus.active,
    'expired' => LicenseStatus.expired,
    'suspended' => LicenseStatus.suspended,
    'revoked' => LicenseStatus.revoked,
    _ => throw FormatException('Unknown license status: $raw'),
  };
}

/// Pure domain entity representing a device- and product-bound license.
///
/// NOTE: Security-sensitive expiry checks MUST compare [expiresAtUtc] against
/// a server-authoritative timestamp (`serverNowUtc`), never device clock alone.
final class LicenseRecord {
  const LicenseRecord({
    required this.licenseId,
    required this.userId,
    required this.deviceId,
    required this.productId,
    required this.status,
    required this.activatedAtUtc,
    required this.expiresAtUtc,
    required this.revision,
    required this.updatedAtUtc,
    this.updatedBy,
  });

  final String licenseId;
  final String userId;
  final String deviceId;
  final String productId;
  final LicenseStatus status;
  final DateTime activatedAtUtc;
  final DateTime expiresAtUtc;
  final int revision;
  final String? updatedBy;
  final DateTime updatedAtUtc;

  bool isUsableAt(DateTime serverNowUtc) {
    final statusAllowed =
        status == LicenseStatus.trial || status == LicenseStatus.active;
    return statusAllowed && expiresAtUtc.isAfter(serverNowUtc);
  }

  LicenseStatus effectiveStatusAt(DateTime serverNowUtc) {
    if ((status == LicenseStatus.trial || status == LicenseStatus.active) &&
        !expiresAtUtc.isAfter(serverNowUtc)) {
      return LicenseStatus.expired;
    }
    return status;
  }
}
