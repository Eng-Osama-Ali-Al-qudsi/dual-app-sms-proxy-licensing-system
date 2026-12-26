import '../../../../core/errors/result.dart';
import '../../../../core/platform/sms_platform_contract.dart';
import '../../domain/repositories/sms_delivery_repository.dart';

/// Concrete [SmsDeliveryRepository] delegating to [NativeSmsPlatformClient].
final class NativeSmsDeliveryRepository implements SmsDeliveryRepository {
  const NativeSmsDeliveryRepository(this._client);

  final NativeSmsPlatformClient _client;

  @override
  Future<Result<SmsPermissionStatus>> getPermissionStatus() {
    return _client.getPermissionStatus();
  }

  @override
  Future<Result<SmsPermissionStatus>> requestPermissions() {
    return _client.requestPermissions();
  }

  @override
  Future<Result<SimCardState>> getSimState() {
    return _client.getSimState();
  }

  @override
  Future<Result<bool>> isNetworkConnected() {
    return _client.isNetworkConnected();
  }

  @override
  Future<Result<bool>> startGatewayService() {
    return _client.startGatewayService();
  }

  @override
  Future<Result<bool>> stopGatewayService() {
    return _client.stopGatewayService();
  }

  @override
  Future<Result<bool>> isGatewayServiceRunning() {
    return _client.isGatewayServiceRunning();
  }

  @override
  Future<Result<SmsHandoffReceipt>> sendSms({
    required String requestId,
    required String claimToken,
    required String destinationPhone,
    required String messageBody,
  }) {
    return _client.sendSms(
      requestId: requestId,
      claimToken: claimToken,
      destinationPhone: destinationPhone,
      messageBody: messageBody,
    );
  }
}
