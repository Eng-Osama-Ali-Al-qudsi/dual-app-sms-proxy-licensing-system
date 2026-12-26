# 02 - Flutter and Dart Rules

- Follow official Dart (`3.13.x`) and Flutter (`3.47.x`) conventions with sound null safety.
- Respect strict analyzer settings in `analysis_options.yaml` (`strict-casts`, `strict-inference`, `strict-raw-types`, `avoid_dynamic_calls`, `avoid_print`, `unawaited_futures`, `prefer_single_quotes`, `directives_ordering`).
- Keep widgets focused, accessible, and responsive. Reuse shared state widgets (`LoadingStateView`, `EmptyStateView`, `ErrorStateView`, `StatusBadge`).
- Use immutable models and `const` constructors wherever practical.
- Use `Clock.nowUtc()` for domain timestamps so logic stays testable and stored in UTC.
- Use `SafeAppLogger` + `SensitiveDataRedactor` for diagnostic logging — NEVER use `print()` and never log passwords, tokens, OTPs, or SMS bodies.
- Always support **Arabic (RTL)** and **English (LTR)** via `AppLocalizations` and **Light/Dark** Material 3 themes via `AppTheme`.
- Handle loading, success, empty, and error states explicitly on every screen.
- Add unit tests for domain logic/providers and widget tests for UI behavior.
- Before claiming completion, run: `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test`.
- Verify package SDK compatibility before adding or upgrading dependencies; document changes in ADRs when architectural.
