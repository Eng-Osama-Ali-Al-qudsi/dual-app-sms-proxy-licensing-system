import '../../../../core/errors/result.dart';
import '../entities/gateway_info.dart';

/// Pure domain contract for gateway registration and heartbeat management.
abstract interface class GatewayRepository {
  Stream<List<GatewayInfo>> watchGatewaysForOwner(String ownerUid);
  Future<Result<GatewayInfo>> registerGateway({
    required String gatewayId,
    required String ownerUid,
    required String phoneE164,
    required String name,
    int maxSmsPerMinute = 10,
  });
  Future<Result<void>> updateHeartbeat({
    required String gatewayId,
    required bool online,
  });
}
