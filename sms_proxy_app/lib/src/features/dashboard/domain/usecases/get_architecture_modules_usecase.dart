import '../../../../core/errors/result.dart';
import '../entities/architecture_module.dart';
import '../repositories/foundation_status_repository.dart';

/// Use case retrieving the canonical list of registered feature modules.
final class GetArchitectureModulesUseCase {
  const GetArchitectureModulesUseCase(this._repository);

  final FoundationStatusRepository _repository;

  Result<List<ArchitectureModule>> call() => _repository.getRegisteredModules();
}
