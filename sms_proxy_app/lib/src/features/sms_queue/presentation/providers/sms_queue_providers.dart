import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../../sms_delivery/presentation/providers/sms_delivery_providers.dart';
import '../../data/repositories/firebase_sms_queue_repository.dart';
import '../../domain/entities/sms_queue_item.dart';
import '../../domain/repositories/sms_queue_repository.dart';
import '../../domain/usecases/dispatch_queue_item_usecase.dart';

final firebaseSmsQueueRepositoryProvider = Provider<FirebaseSmsQueueRepository>(
  (ref) {
    return FirebaseSmsQueueRepository(
      database: ref.watch(firebaseDatabaseProvider),
      logger: ref.watch(appLoggerProvider),
    );
  },
);

final smsQueueRepositoryProvider = Provider<SmsQueueRepository>((ref) {
  return ref.watch(firebaseSmsQueueRepositoryProvider);
});

final dispatchQueueItemUseCaseProvider = Provider<DispatchQueueItemUseCase>((
  ref,
) {
  return DispatchQueueItemUseCase(
    queueRepository: ref.watch(smsQueueRepositoryProvider),
    deliveryRepository: ref.watch(smsDeliveryRepositoryProvider),
    rateLimiter: ref.watch(smsRateLimiterProvider),
    clock: ref.watch(clockProvider),
  );
});

final gatewaySmsQueueStreamProvider =
    StreamProvider.family<List<SmsQueueItem>, String>((ref, gatewayId) {
      return ref
          .watch(firebaseSmsQueueRepositoryProvider)
          .watchQueueForGateway(gatewayId);
    });
