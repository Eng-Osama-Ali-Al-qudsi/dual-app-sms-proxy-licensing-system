import '../../../../core/errors/result.dart';
import '../entities/device_request.dart';

/// Pure domain contract for submitting and observing device activation requests.
abstract interface class DeviceActivationRepository {
  Stream<List<DeviceRequest>> watchRequestsForUser(String userId);
  Future<Result<DeviceRequest>> submitRequest({
    required String requestId,
    required String userId,
    required String deviceId,
    required String gatewayId,
    required String productId,
    required ActivationChannel channel,
    String? contactPhoneE164,
    String? deviceLabel,
  });
}
