import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../data/repositories/firebase_device_activation_repository.dart';
import '../../domain/entities/device_request.dart';
import '../../domain/repositories/device_activation_repository.dart';

final deviceActivationRepositoryProvider = Provider<DeviceActivationRepository>(
  (ref) {
    return FirebaseDeviceActivationRepository(
      database: ref.watch(firebaseDatabaseProvider),
      clock: ref.watch(clockProvider),
      logger: ref.watch(appLoggerProvider),
    );
  },
);

final userDeviceRequestsStreamProvider =
    StreamProvider.family<List<DeviceRequest>, String>((ref, userId) {
      return ref
          .watch(deviceActivationRepositoryProvider)
          .watchRequestsForUser(userId);
    });
