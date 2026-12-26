# 07 - Testing Rules

- Maintain real, evidence-based tests across every layer:
  - **Unit tests:** entities, validators, redaction, state transitions, use cases, mappers, Riverpod providers/DI overrides.
  - **Widget tests:** loading/empty/error/success states, Arabic RTL & English LTR rendering, Light/Dark themes, GoRouter navigation.
  - **Firebase tests (Stage 4+):** unauthenticated access, cross-user ownership, self-approval denial, forged license denial, invalid queue transitions, concurrent atomic claiming.
  - **Android Kotlin tests (Stage 5+):** `MethodChannel("com.sms_proxy/sms")` argument validation, permission denial, delivery result mapping, retry/recovery behavior.
  - **Integration tests (Stage 8):** end-to-end `sms-client` → Firebase → `sms_proxy_app` → `SmsManager` → status update flow.
- Test failure paths, boundary values, duplicate requests, offline/network loss, expired licenses, and permission denial — not just happy paths.
- Keep unit tests deterministic using injected fakes and `Clock` abstractions.
- Never claim mocked tests prove live Firebase security or real physical-device SMS delivery.
- Report exact statuses honestly: `PASS`, `FAIL`, `BLOCKED`, or `NOT TESTED` with the exact executed command and summary output.
- Mandatory Flutter verification commands before closing a stage touching Flutter code:
  ```powershell
  flutter pub get
  dart format --output=none --set-exit-if-changed .
  flutter analyze
  flutter test
  ```
- Never weaken assertions, skip failing tests silently, or hide warnings.
