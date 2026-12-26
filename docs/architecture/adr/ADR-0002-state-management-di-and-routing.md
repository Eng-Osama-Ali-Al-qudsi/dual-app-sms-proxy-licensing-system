# ADR-0002: State Management, Dependency Injection, and Routing

- **Status:** Accepted
- **Date:** 2026-12-25
- **Stage:** Stage 2 — Architecture & Engineering Foundations

## Context
Both applications need predictable state management, testable dependency injection (for repository/Firebase/MethodChannel overrides), and declarative routing ready for auth/role/license guards in later stages.

## Decision
1. Use **`flutter_riverpod: ^3.5.0`** (resolved `3.5.0`, compatible with Dart `^3.12.0` / SDK `3.13.2`) for both state management and explicit dependency injection (`Provider`, `Notifier`, `NotifierProvider`, `ProviderScope`). Avoid legacy `StateNotifier`/`StateProvider` APIs.
2. Use **`go_router: ^18.2.1`** (resolved `18.2.1`, compatible with Dart `^3.12.0` / SDK `3.13.2`) wired through Riverpod (`goRouterProvider`) with typed route constants (`AppRoutes`) and localized error/404 builder.
3. Use Flutter SDK **`flutter_localizations`** with **`intl: ^0.20.3`** (matching the exact SDK pin) for bilingual Arabic (RTL) / English (LTR) support with live switching.
4. Defer Firebase, secure storage, permission, device info, and connectivity plugins until Stages 4–5 to prevent premature coupling.

## Consequences
- Seamless unit/widget testing via `ProviderContainer` and `ProviderScope` overrides.
- Clean migration path to Stage 4–6 route guards based on auth, device approval, and license state.
- Strict adherence to Riverpod 3 `Notifier` APIs.
