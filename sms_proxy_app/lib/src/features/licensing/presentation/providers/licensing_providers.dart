import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/di/firebase_providers.dart';
import '../../data/repositories/firebase_license_repository.dart';
import '../../domain/entities/license_record.dart';
import '../../domain/repositories/license_repository.dart';

final licenseRepositoryProvider = Provider<LicenseRepository>((ref) {
  return FirebaseLicenseRepository(
    database: ref.watch(firebaseDatabaseProvider),
    clock: ref.watch(clockProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final allLicensesStreamProvider = StreamProvider<List<LicenseRecord>>((ref) {
  return ref.watch(licenseRepositoryProvider).watchAllLicenses();
});
