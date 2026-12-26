---
name: architecture-review
description: Audit Clean Architecture boundaries, canonical feature naming, SOLID dependency direction, Riverpod 3 DI wiring, GoRouter structure, and ADR compliance across the repository.
---

# Architecture Review

## When to Use
Use after creating or refactoring features, adding dependencies, changing folder layouts, or before approving major stage milestones (especially Stages 2, 5, 6, 7, and 8).

## Execution Steps
1. Read `docs/architecture/ARCHITECTURE.md`, `DEPENDENCY_MAP.md`, `DATA_FLOW.md`, ADRs, and `.claude/rules/01-architecture.md`.
2. Inspect directory structure for duplicate or non-canonical feature names (ensure only the 10 approved features exist in `sms_proxy_app`).
3. Verify `domain/` purity: check that zero files in `**/domain/**` import `flutter`, `flutter_riverpod`, `go_router`, `firebase_*`, or platform channels.
4. Verify dependency direction: `presentation` → `domain` ← `data`, `shared` independent of features, `sms_proxy_app` and `sms-client` independently buildable.
5. Verify error handling uses sealed `Result<T>` and `Failure` (no raw SDK exceptions leaking into widgets).
6. Check DI and routing: Riverpod 3 modern APIs (`Provider`, `Notifier`, `NotifierProvider`), no legacy `StateNotifier`/`StateProvider` unless justified, typed routes in `AppRoutes`.
7. Check whether any structural change requires a new or updated ADR under `docs/architecture/adr/`.

## Success Criteria
- Zero layer boundary violations or circular dependencies.
- Zero duplicate feature folders or dead scaffolding.
- All significant architectural decisions reflected accurately in `docs/architecture/` and ADRs.
- `flutter analyze` exits `0` under strict analyzer rules.

## Failure Criteria
- UI widgets directly querying Firebase, platform channels, or performing business logic.
- `domain/` depending on Flutter UI, Riverpod, Firebase, or plugins.
- Cross-app code coupling breaking independent builds of `sms_proxy_app` and `sms-client`.
- Unjustified dependency additions or unrecorded architectural shifts.

## Verification Tests
- Static import audit across `lib/src/features/**/domain/` and `lib/src/shared/`.
- Verify `sms_proxy_app` feature directories match the 10 canonical names.
- Run `flutter analyze` and `flutter test` to confirm DI overrides and architecture tests pass.

## Handoff Report
Include reviewed scope, dependency audit table (PASS/VIOLATION per rule), required ADR updates, prioritized refactor recommendations, and final architectural approval status.
