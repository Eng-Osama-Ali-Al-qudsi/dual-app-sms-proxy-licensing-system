import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../data/repositories/firebase_gateway_repository.dart';
import '../../domain/entities/gateway_info.dart';
import '../../domain/repositories/gateway_repository.dart';

final gatewayRepositoryProvider = Provider<GatewayRepository>((ref) {
  return FirebaseGatewayRepository(
    database: ref.watch(firebaseDatabaseProvider),
    logger: ref.watch(appLoggerProvider),
    clock: ref.watch(clockProvider),
  );
});

final ownerGatewaysProvider = StreamProvider.family<List<GatewayInfo>, String>((
  ref,
  ownerUid,
) {
  return ref.watch(gatewayRepositoryProvider).watchGatewaysForOwner(ownerUid);
});
