/// Abstract network connectivity states independent from third-party plugins.
enum NetworkStatus { online, offline, unknown }

/// Repository/service contract for observing device connectivity.
///
/// Concrete plugin-backed implementation will be bound in Stage 5.
abstract interface class ConnectivityService {
  Future<NetworkStatus> currentStatus();
  Stream<NetworkStatus> watchStatus();
}
