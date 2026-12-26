import '../../../../core/errors/result.dart';
import '../../../../core/platform/sms_platform_contract.dart';
import '../../domain/repositories/local_dispatch_ledger_repository.dart';

/// Bridges the pure domain ledger contract to the crash-safe Kotlin SharedPreferences store.
final class PlatformDispatchLedgerRepository
    implements LocalDispatchLedgerRepository {
  const PlatformDispatchLedgerRepository(this._client);

  final NativeSmsPlatformClient _client;

  @override
  Future<Result<List<DispatchLedgerEntry>>> getPendingSyncResults() {
    return _client.getPendingDispatchResults();
  }

  @override
  Future<Result<List<DispatchLedgerEntry>>> getAllEntries() {
    return _client.getAllDispatchEntries();
  }

  @override
  Future<Result<int>> reconcileInterruptedDispatches() {
    return _client.reconcileInterruptedDispatches();
  }

  @override
  Future<Result<bool>> acknowledgeSyncedResult(String requestId) {
    return _client.acknowledgeSyncedResult(requestId);
  }
}
