import '../../../../core/errors/result.dart';
import '../../../../core/platform/sms_platform_contract.dart';

/// Pure domain contract for durable local dispatch tracking preventing duplicates.
abstract interface class LocalDispatchLedgerRepository {
  Future<Result<List<DispatchLedgerEntry>>> getPendingSyncResults();
  Future<Result<List<DispatchLedgerEntry>>> getAllEntries();
  Future<Result<int>> reconcileInterruptedDispatches();
  Future<Result<bool>> acknowledgeSyncedResult(String requestId);
}
