# Dependency Map

## 1. Layer Dependency Rules (Allowed Directions)

```mermaid
flowchart TD
    APP["app (router, theme, localization)"] --> CORE["core (config, constants, di, errors, utils, security)"]
    APP --> PRES["feature/presentation"]
    PRES --> DOM["feature/domain"]
    PRES --> SHARED["shared (widgets, extensions)"]
    PRES --> CORE
    DATA["feature/data"] --> DOM
    DATA --> CORE
    DI["feature/presentation/providers (DI wiring)"] --> DATA
    DI --> DOM
    DOM --> CORE_PURE["core pure Dart (errors, utils, security, network)"]
```

### Forbidden Dependencies
- `domain/` MUST NOT import `flutter`, `flutter_riverpod`, `go_router`, `firebase_*`, or platform channels.
- `shared/` MUST NOT depend on any specific feature module.
- `feature A / domain` MUST NOT depend on `feature B / data` or `feature B / presentation`.
- UI widgets MUST NOT contain business validation, database queries, or direct `MethodChannel` calls.
- `sms_proxy_app` and `sms-client` MUST remain completely independent Flutter packages (no direct cross-app imports).

---

## 2. Stage 2 Verified Package Dependencies (`sms_proxy_app`)

| Package | Constraint (`pubspec.yaml`) | Resolved (`pubspec.lock`) | Purpose | Layer |
|---|---|---|---|---|
| `flutter` | SDK | SDK (`3.47.2`) | UI framework | `app`, `shared`, `presentation` |
| `flutter_localizations` | SDK | SDK | Material/Widgets/Cupertino AR/EN delegates | `app` |
| `flutter_riverpod` | `^3.5.0` | `3.5.0` | State management & explicit DI | `core/di`, `app`, `presentation` |
| `go_router` | `^18.2.1` | `18.2.1` | Declarative navigation & route guards | `app/router`, `presentation` |
| `intl` | `^0.20.3` | `0.20.3` | Internationalization (matches SDK pin) | `app/localization` |
| `cupertino_icons` | `^1.0.8` | `1.0.9` | Template icon asset font | `presentation` |
| `flutter_test` (dev) | SDK | SDK | Unit & widget testing | `test/` |
| `flutter_lints` (dev) | `^6.0.0` | `6.0.0` | Baseline Dart/Flutter lints | static analysis |

### Deferred Packages (NOT Added in Stage 2)
| Package | Planned Stage | Reason Deferred |
|---|---|---|
| `firebase_core`, `firebase_auth`, `firebase_database` | Stage 4 | No Firebase project or config yet; avoid premature integration |
| `flutter_secure_storage` | Stage 5 | Added when secure local token/gateway metadata storage is implemented |
| `permission_handler` | Stage 5 | Added with Android SMS runtime permission flow |
| `device_info_plus` | Stage 5/6 | Added with device registration & binding |
| `connectivity_plus` | Stage 5 | Abstracted via `ConnectivityService`; plugin bound in Stage 5 |

---

## 3. Feature Module Dependency Matrix (Target)

| Feature | Stage | Depends On (Domain Contracts Only) |
|---|---|---|
| `dashboard` | 2 (foundation) | `core` |
| `authentication` | 5 | `core` |
| `gateway_management` | 5 | `core`, `authentication` |
| `sms_queue` | 5 | `core`, `gateway_management`, `licensing` |
| `sms_delivery` | 5 | `core`, `sms_queue`, `audit_logs` |
| `audit_logs` | 5 | `core` |
| `device_activation` | 6 | `core`, `authentication` |
| `device_approval` | 6 | `core`, `device_activation`, `audit_logs` |
| `licensing` | 6 | `core`, `device_approval`, `audit_logs` |
| `administrator` | 6 | `core`, `device_approval`, `licensing`, `audit_logs` |

---

## 4. Android Toolchain Matrix (Verified Locally)

| Tool | Configured / Installed | Flutter 3.47.2 Minimum | Flutter 3.47.2 Warning Below | Status |
|---|---|---|---|---|
| Flutter / Dart | `3.47.2` / `3.13.2` | — | — | OK |
| Java (Project Bytecode / `JAVA_HOME`) | `17` (`17.0.9` LTS) | `17` | `17` | OK |
| Android Studio Bundled JBR | `21.0.10` | `21` (for IDE) | — | OK (IDE runtime) |
| Gradle Wrapper | `9.3.1` | `8.14.0` | `9.1.0` | OK |
| Android Gradle Plugin (AGP) | `9.1.0` | `8.11.1` | `9.0.1` | OK |
| Kotlin Gradle Plugin | `2.4.0` | `2.2.20` | `2.3.20` | OK |
| `compileSdk` / `targetSdk` | `36` | — | — | OK |
| `minSdk` | `24` | `23` | `24` | OK |
| `ndkVersion` | `28.2.13676358` | — | — | OK |
