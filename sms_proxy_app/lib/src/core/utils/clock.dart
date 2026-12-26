/// Abstraction for reading current time in UTC to keep domain logic testable.
abstract interface class Clock {
  /// Returns the current timestamp in UTC.
  DateTime nowUtc();
}

/// Default production clock backed by system UTC time.
///
/// NOTE: For security-sensitive checks such as license expiration (Stage 6),
/// device time MUST NOT be trusted alone; server-authoritative timestamps
/// from Firebase are required.
final class SystemUtcClock implements Clock {
  const SystemUtcClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}
