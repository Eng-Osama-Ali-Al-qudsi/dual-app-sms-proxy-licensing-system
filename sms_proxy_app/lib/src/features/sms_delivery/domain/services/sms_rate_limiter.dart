/// Sliding-window per-gateway SMS rate limiter enforcing carrier/safety limits.
final class SmsRateLimiter {
  SmsRateLimiter({
    this.maxPerWindow = 10,
    this.window = const Duration(minutes: 1),
  }) : assert(maxPerWindow >= 1, 'maxPerWindow must be >= 1');

  final int maxPerWindow;
  final Duration window;
  final Map<String, List<DateTime>> _timestampsByGateway =
      <String, List<DateTime>>{};

  /// Checks whether sending is permitted and records the send slot if allowed.
  bool allowSend({required String gatewayId, required DateTime nowUtc}) {
    final cutoff = nowUtc.subtract(window);
    final history = _timestampsByGateway.putIfAbsent(
      gatewayId,
      () => <DateTime>[],
    );
    history.removeWhere((ts) => !ts.isAfter(cutoff));
    if (history.length >= maxPerWindow) {
      return false;
    }
    history.add(nowUtc);
    return true;
  }

  /// Returns how many sends remain in the current window for [gatewayId].
  int remaining({required String gatewayId, required DateTime nowUtc}) {
    final cutoff = nowUtc.subtract(window);
    final history = _timestampsByGateway[gatewayId];
    if (history == null) {
      return maxPerWindow;
    }
    final active = history.where((ts) => ts.isAfter(cutoff)).length;
    final left = maxPerWindow - active;
    return left < 0 ? 0 : left;
  }
}
