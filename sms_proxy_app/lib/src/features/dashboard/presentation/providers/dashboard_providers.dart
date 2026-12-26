import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/result.dart';
import '../../data/repositories/local_foundation_status_repository.dart';
import '../../domain/entities/architecture_module.dart';
import '../../domain/repositories/foundation_status_repository.dart';
import '../../domain/usecases/get_architecture_modules_usecase.dart';

/// Dependency injection provider for [FoundationStatusRepository].
final foundationStatusRepositoryProvider = Provider<FoundationStatusRepository>(
  (ref) {
    return const LocalFoundationStatusRepository();
  },
);

/// Dependency injection provider for [GetArchitectureModulesUseCase].
final getArchitectureModulesUseCaseProvider =
    Provider<GetArchitectureModulesUseCase>((ref) {
      return GetArchitectureModulesUseCase(
        ref.watch(foundationStatusRepositoryProvider),
      );
    });

/// Exposes the registered architecture modules result to presentation widgets.
final architectureModulesProvider = Provider<Result<List<ArchitectureModule>>>((
  ref,
) {
  return ref.watch(getArchitectureModulesUseCaseProvider)();
});
