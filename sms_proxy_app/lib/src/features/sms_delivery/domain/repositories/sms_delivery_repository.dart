import '../../../../core/errors/result.dart';
import '../../../../core/platform/sms_platform_contract.dart';

/// Pure domain contract for native Android SMS operations.
abstract interface class SmsDeliveryRepository {
  Future<Result<SmsPermissionStatus>> getPermissionStatus();
  Future<Result<SmsPermissionStatus>> requestPermissions();
  Future<Result<SimCardState>> getSimState();
  Future<Result<bool>> isNetworkConnected();
  Future<Result<bool>> startGatewayService();
  Future<Result<bool>> stopGatewayService();
  Future<Result<bool>> isGatewayServiceRunning();
  Future<Result<SmsHandoffReceipt>> sendSms({
    required String requestId,
    required String claimToken,
    required String destinationPhone,
    required String messageBody,
  });
}
