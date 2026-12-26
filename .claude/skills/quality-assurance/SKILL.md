---
name: quality-assurance
description: Perform evidence-based Flutter, Kotlin, Firebase, concurrency, localization, and regression testing without weakening assertions or making unverified claims.
---

# Quality Assurance

## When to Use
Use before closing any stage, after bug fixes or refactors, or when verifying integration flows across `sms_proxy_app`, Firebase, Android Kotlin, and `sms-client`.

## Execution Steps
1. Read `docs/project/STAGE_TRACKER.md`, `.claude/rules/07-testing.md`, and the acceptance criteria for the current stage.
2. Inspect `git status --short` and the exact files/features under test.
3. Define test scope covering happy paths, error paths, edge cases, permissions, offline loss, and concurrency risks.
4. Run formatting, static analysis, and all existing automated tests first to establish a baseline.
5. Add missing tests only within the authorized stage scope (do not modify unrelated production code).
6. Test failure paths explicitly: invalid inputs, permission denial, network loss, unauthorized access, duplicate requests, expired licenses, stale claims.
7. Run applicable build verification (e.g., `flutter build apk --debug`) when dependencies, Android config, or native code changed.
8. Record exact executed commands, exit codes, test counts, warnings, and real outputs.

## Success Criteria
- Every reported test status uses `PASS`, `FAIL`, `BLOCKED`, or `NOT TESTED` with real execution evidence.
- Zero suppressed warnings, skipped failing tests, or weakened assertions.
- Flutter apps pass `dart format --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test`.
- Real integration and physical-device SMS claims are backed by real environment execution (never mocks alone).

## Failure Criteria
- Claiming tests passed without executing them.
- Treating mocked tests as proof of live Firebase Rules or real SIM SMS delivery.
- Modifying unrelated features or silently hiding failures/warnings.

## Verification Tests
- Flutter unit tests (domain logic, validators, redaction, state transitions, Riverpod DI overrides).
- Flutter widget tests (loading/empty/error/success, Arabic RTL & English LTR, Light/Dark themes, routing).
- Firebase rules & transaction concurrency tests (Stage 4+).
- Android Kotlin unit/instrumentation checks for `MethodChannel("com.sms_proxy/sms")` and permissions (Stage 5+).
- End-to-end integration matrix (Stage 8) with physical-device SMS explicitly gated behind user approval.

## Handoff Report
Include commands executed, exit codes, test counts, categorized PASS/FAIL/BLOCKED/NOT TESTED table, discovered defects with severity and repro steps, and clear release/stage readiness verdict.
