import '../../../../core/errors/result.dart';
import '../entities/architecture_module.dart';

/// Repository contract exposing the registered architecture modules.
abstract interface class FoundationStatusRepository {
  Result<List<ArchitectureModule>> getRegisteredModules();
}
