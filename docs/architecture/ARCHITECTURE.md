# System Architecture

## 1. Architecture Style

The repository is a modular monorepo containing **two independently buildable Flutter Android applications** sharing a documented Firebase contract:

1. `sms_proxy_app` — Android SMS Gateway & Admin/Licensing host (`com.oqdigital.sms_proxy_app`)
2. `sms-client` — Standalone client application (to be initialized in Stage 7)

Internal application architecture follows:

- **Feature-First Organization** (10 canonical feature modules inside `sms_proxy_app`)
- **Clean Architecture** (`data` → `domain` ← `presentation`)
- **SOLID Principles & Dependency Inversion**
- **Repository Pattern** with typed `Result<T>` and sealed `Failure` models
- **Explicit Dependency Injection** via `flutter_riverpod` (`^3.5.0`)
- **Declarative Routing** via `go_router` (`^18.2.1`)

## 2. Canonical Directory Structure (`sms_proxy_app`)

```text
sms_proxy_app/
  lib/
    main.dart
    src/
      app/
        app.dart
        localization/       # Arabic (RTL) & English (LTR)
        router/             # GoRouter configuration & typed route names
        theme/              # Material 3 light & dark themes
      core/
        config/             # Non-sensitive AppConfig & environment enum
        constants/          # AppConstants (preserved applicationId, policy values)
        di/                 # Core Riverpod providers (config, clock, logger, locale, theme)
        errors/             # Result<T>, Failure hierarchy, AppException
        network/            # Connectivity abstraction
        platform/           # Future native MethodChannel abstraction (Stage 5)
        security/           # SensitiveDataRedactor
        utils/              # Clock (UTC), Validators, SafeAppLogger
      features/
        authentication/
        device_activation/
        device_approval/
        gateway_management/
        sms_queue/
        sms_delivery/
        licensing/
        administrator/
        audit_logs/
        dashboard/          # Stage 2 reference implementation
      shared/
        extensions/         # BuildContext helpers
        models/
        services/
        widgets/            # LoadingStateView, EmptyStateView, ErrorStateView, StatusBadge
```

Each feature separates:
- `data/` (`datasources`, `mappers`, `models`, `repositories`)
- `domain/` (`entities`, `repositories`, `usecases`)
- `presentation/` (`controllers`, `providers`, `screens`, `widgets`)

**Layer Rule:** `domain/` MUST NEVER import Flutter UI, Firebase SDKs, or platform plugins.

### Consolidated Duplicate Folders (Stage 2)
The following empty duplicate directories were removed after verifying zero hidden files and zero references:
- `auth/` → `authentication/`
- `activation/` → `device_activation/`
- `admin/` → `administrator/`
- `sms_gateway/` → `gateway_management/`

## 3. Applications

### 1. SMS Proxy (`sms_proxy_app`)
- Android `applicationId` / `namespace`: `com.oqdigital.sms_proxy_app` (preserved)
- Stage 2 foundation live: Riverpod DI, GoRouter, Material 3 Light/Dark, AR RTL / EN LTR localization, Foundation Overview & Settings screens, core `Result`/`Failure`/`Validators`/`Clock`/`SensitiveDataRedactor`.
- Planned (Stages 4–6): Authentication, Gateway Management, Device Activation/Approval, Licensing (30-day trial, server-authoritative time), Atomic SMS Queue (`runTransaction`), Native Kotlin SMS (`MethodChannel("com.sms_proxy/sms")`), Audit Logs.

### 2. SMS Client (`sms-client`)
- Planned (Stage 7): Independent Flutter project for user auth, `connectByPhone`, activation request, license check, SMS request creation, and lifecycle tracking.

## 4. Firebase (Planned — Stage 4)
- Services: Firebase Authentication (Email/Password) & Firebase Realtime Database.
- Starts in Locked Mode, deny-by-default rules, ownership validation, administrator protection, atomic queue claiming (`runTransaction`).

## 5. SMS Lifecycle & Native Android Constraints (Planned — Stage 5)
- Lifecycle: `queued` → `processing` → `sent` | `failed` | `retry_pending`.
- Exactly-once delivery is NOT claimed; idempotency keys, claim tokens, and reconciliation handle crashes.
- Native bridge: `MethodChannel("com.sms_proxy/sms")` in Kotlin, isolated behind `core/platform` and feature data sources.
- **Hard Constraint:** NEVER use Android `dataSync` foreground service type.

## 6. Architecture Documents & ADRs
- [DATA_FLOW.md](DATA_FLOW.md)
- [DEPENDENCY_MAP.md](DEPENDENCY_MAP.md)
- [SECURITY_ARCHITECTURE.md](SECURITY_ARCHITECTURE.md)
- [ADR Index](adr/)
  - [ADR-0001: Clean Architecture and Canonical Feature Naming](adr/ADR-0001-clean-architecture-and-feature-naming.md)
  - [ADR-0002: State Management, DI, and Routing](adr/ADR-0002-state-management-di-and-routing.md)
  - [ADR-0003: Android Toolchain Compatibility](adr/ADR-0003-android-toolchain-compatibility.md)
  - [ADR-0004: Secure Release Signing Strategy](adr/ADR-0004-release-signing-strategy.md)
