---
name: flutter-feature
description: Implement maintainable Flutter features using Clean Architecture, feature-first organization, Riverpod 3 DI, GoRouter, Result/Failure error handling, AR/EN localization, and testable business logic.
---

# Flutter Feature Development

## When to Use
Use whenever creating or updating a feature inside `sms_proxy_app/lib/src/features/<feature_name>/` or `sms-client/`.

## Execution Steps
1. Verify the feature uses one of the 10 canonical names (never `auth`, `activation`, `admin`, `sms_gateway`).
2. Read `.claude/rules/01-architecture.md`, `02-flutter.md`, `05-dart-standards.md`, and `10-error-handling.md`.
3. Inspect existing files, contracts, providers, routes, and tests before editing.
4. Separate responsibilities cleanly:
   - `domain/`: pure Dart entities, abstract repository interfaces, use cases returning `Result<T>`.
   - `data/`: DTOs/models, mappers, data sources, repository implementations mapping `AppException`/SDK exceptions → sealed `Failure`.
   - `presentation/`: Riverpod 3 `Notifier`/`Provider` wiring, Material 3 widgets handling loading, empty, error, and success states.
5. Wire dependencies explicitly via Riverpod providers and add typed routes in `AppRoutes`/`AppRouter`.
6. Localize all user-facing strings in Arabic (RTL) and English (LTR) via `AppLocalizations` and support Light/Dark themes.
7. Route diagnostic logs through `SafeAppLogger` (`SensitiveDataRedactor`) and read time via `Clock.nowUtc()`.

## Success Criteria
- Zero Flutter/Riverpod/GoRouter/Firebase imports inside `domain/`.
- Zero business logic inside widgets and zero `print()` calls.
- All user-facing states (`loading`, `empty`, `error`, `success`) implemented and localized (AR RTL / EN LTR).
- All formatting, strict analysis, and tests exit `0`.

## Failure Criteria
- Reintroducing duplicate feature directories or circular/cross-app dependencies.
- Throwing raw SDK exceptions into UI or logging unredacted PII/tokens/SMS content.
- Missing tests or unverified compatibility when adding dependencies.

## Verification Tests
Run inside the target Flutter app directory:
```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
Include unit tests for domain use cases/validators/mappers/Riverpod providers and widget tests for UI states and RTL/LTR behavior.

## Handoff Report
List created/modified files, added packages (with SDK compatibility notes), exact commands executed, test counts/results, and any remaining issues or follow-up items.
