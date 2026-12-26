import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/validators.dart';

/// Builds a safe WhatsApp handoff URI (`https://wa.me/...`) containing ONLY
/// the unique activation request identifiers (zero secrets or SMS contents).
///
/// NOTE: Generating or opening this URI does NOT prove a WhatsApp message was
/// sent or received. Approval still requires an authenticated Admin writing
/// `/device_requests/{id}` + `/licenses/{id}` + `/devices/{id}`.
abstract final class WhatsAppActivationUriBuilder {
  static Result<Uri> build({
    required String targetPhoneE164,
    required String requestId,
    required String deviceId,
    required String productId,
  }) {
    final phoneRes = Validators.phoneNumber(targetPhoneE164);
    if (phoneRes.isFailure) return Err<Uri>(phoneRes.failureOrNull!);

    final reqRes = Validators.identifier(requestId, fieldName: 'request_id');
    if (reqRes.isFailure) return Err<Uri>(reqRes.failureOrNull!);

    final devRes = Validators.identifier(deviceId, fieldName: 'device_id');
    if (devRes.isFailure) return Err<Uri>(devRes.failureOrNull!);

    final prod = productId.trim();
    if (prod.length < 2 || prod.length > 64) {
      return const Err<Uri>(
        ValidationFailure(
          code: 'invalid_product_id',
          message: 'product_id must be between 2 and 64 characters.',
        ),
      );
    }

    final digitsOnly = phoneRes.dataOrNull!.replaceAll('+', '');
    final text =
        'SMS Proxy Activation Request\n'
        'request_id: ${reqRes.dataOrNull}\n'
        'device_id: ${devRes.dataOrNull}\n'
        'product_id: $prod';

    return Success<Uri>(
      Uri.https('wa.me', '/$digitsOnly', <String, String>{'text': text}),
    );
  }
}
