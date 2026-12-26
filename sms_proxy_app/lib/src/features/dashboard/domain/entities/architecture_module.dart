/// Readiness state of an architectural feature module.
enum ModuleReadiness { foundationReady, planned }

/// Pure domain entity describing one registered feature module.
///
/// Must remain free of Flutter and Firebase dependencies.
final class ArchitectureModule {
  const ArchitectureModule({
    required this.id,
    required this.targetStage,
    required this.readiness,
  });

  final String id;
  final int targetStage;
  final ModuleReadiness readiness;
}
