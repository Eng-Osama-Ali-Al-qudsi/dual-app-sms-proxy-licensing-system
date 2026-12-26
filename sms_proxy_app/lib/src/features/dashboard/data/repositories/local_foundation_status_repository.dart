import '../../../../core/errors/result.dart';
import '../../domain/entities/architecture_module.dart';
import '../../domain/repositories/foundation_status_repository.dart';

/// Local, read-only implementation reflecting actual Stage 2 module status.
///
/// No fake Firebase or SMS connectivity is simulated here.
final class LocalFoundationStatusRepository
    implements FoundationStatusRepository {
  const LocalFoundationStatusRepository();

  static const List<ArchitectureModule> _modules = <ArchitectureModule>[
    ArchitectureModule(
      id: 'dashboard',
      targetStage: 2,
      readiness: ModuleReadiness.foundationReady,
    ),
    ArchitectureModule(
      id: 'authentication',
      targetStage: 5,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'gateway_management',
      targetStage: 5,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'sms_queue',
      targetStage: 5,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'sms_delivery',
      targetStage: 5,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'audit_logs',
      targetStage: 5,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'device_activation',
      targetStage: 6,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'device_approval',
      targetStage: 6,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'licensing',
      targetStage: 6,
      readiness: ModuleReadiness.planned,
    ),
    ArchitectureModule(
      id: 'administrator',
      targetStage: 6,
      readiness: ModuleReadiness.planned,
    ),
  ];

  @override
  Result<List<ArchitectureModule>> getRegisteredModules() {
    return const Success<List<ArchitectureModule>>(_modules);
  }
}
