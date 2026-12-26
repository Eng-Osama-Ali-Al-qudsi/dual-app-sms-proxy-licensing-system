# 01 - Architecture Rules

- Apply **Feature-First + Clean Architecture** (`data`, `domain`, `presentation`).
- Use only the **10 canonical feature directories** in `sms_proxy_app/lib/src/features/`:
  `authentication`, `device_activation`, `device_approval`, `gateway_management`,
  `sms_queue`, `sms_delivery`, `licensing`, `administrator`, `audit_logs`, `dashboard`.
  Never reintroduce duplicate short names (`auth`, `activation`, `admin`, `sms_gateway`).
- Separate `data`, `domain`, and `presentation` responsibilities strictly.
- `domain/` must be pure Dart: NO imports from `flutter`, `flutter_riverpod`, `go_router`, `firebase_*`, or platform channels.
- Use abstract repository interfaces in `domain/` and concrete implementations in `data/`.
- Propagate errors across layers using sealed `Result<T>` (`Success`/`Err`) and `Failure` types — never leak raw exceptions to UI.
- Use explicit dependency injection via **Riverpod 3** (`Provider`, `Notifier`, `NotifierProvider`, `ProviderScope`). Avoid legacy `StateNotifier`/`StateProvider`.
- Use **GoRouter** wired via `goRouterProvider` with typed route constants (`AppRoutes`).
- Keep business logic out of widgets.
- Avoid circular dependencies and cross-app imports (`sms_proxy_app` and `sms-client` remain independently buildable).
- Document architectural decisions in `docs/architecture/adr/` (see ADR-0001 through ADR-0004).
