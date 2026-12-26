# CLAUDE.md
# Dual-App SMS Proxy & Licensing System

## 1. Project Identity

- **Project:** Dual-App SMS Proxy & Licensing System
- **Repository:** `dual-app-sms-proxy-licensing-system`
- **Applications:**
  1. `sms_proxy_app` — Android SMS Gateway & Admin/Licensing host (`applicationId` / `namespace`: `com.oqdigital.sms_proxy_app`)
  2. `sms-client` — Standalone client Flutter application (planned Stage 7)
- **Backend & Platform:** Firebase Authentication, Firebase Realtime Database, Android Native Kotlin, Flutter `3.47.x` / Dart `3.13.x`

## 2. Mandatory Working Rules (Non-Negotiable)

1. Read this file, `docs/project/STAGE_TRACKER.md`, and relevant `.claude/rules/*.md` before editing.
2. Inspect existing files and `git status --short` before modifying anything.
3. Never assume a file is empty or unimportant without reading it.
4. Never delete existing files without documented reason and verification.
5. Never skip stages or implement future-stage deliverables prematurely.
6. Never mark a stage `APPROVED` without explicit user approval.
7. Never invent Firebase configs, UIDs, credentials, or signing keys.
8. Never hardcode passwords, API keys, service account private keys, or signing secrets.
9. Never claim a test, build, or deployment passed without actually executing it.
10. Never hide errors, warnings, or failed checks.
11. Preserve Android identity verbatim: `com.oqdigital.sms_proxy_app`.
12. Never use Android `dataSync` foreground service type in any stage.

## 3. Requirement Priority Order

When instructions conflict:
1. Original assignment requirements provided by the user.
2. Most recent explicit user instruction.
3. `CLAUDE.md`.
4. `.claude/rules/*.md`.
5. Architecture docs & ADRs (`docs/architecture/`).
6. Engineering judgment.

Document any conflict affecting security, app identity, database schema, or stage boundaries before acting.

## 4. Strict 8-Stage Governance

| Stage | Name |
|---|---|
| 1 | Project Creation & Environment Verification |
| 2 | Architecture & Engineering Foundations |
| 3 | Claude Code Rules, Skills & Governance |
| 4 | Firebase Configuration & Security |
| 5 | SMS Proxy Application |
| 6 | Licensing & Device Approval |
| 7 | SMS Client Application |
| 8 | Integration, Testing & Documentation |

Allowed statuses in `docs/project/STAGE_TRACKER.md`:
`NOT_STARTED` | `IN_PROGRESS` | `BLOCKED` | `READY_FOR_REVIEW` | `APPROVED` | `FAILED`

Only work on the currently authorized stage. Stop at `READY_FOR_REVIEW` and wait for user approval.

## 5. Rules Index (`.claude/rules/`)

| File | Coverage |
|---|---|
| [00-workflow.md](.claude/rules/00-workflow.md) | Stage Governance & BLOCKED Escalation |
| [01-architecture.md](.claude/rules/01-architecture.md) | Clean Architecture, Canonical Features, SOLID, DI & Routing |
| [02-flutter.md](.claude/rules/02-flutter.md) | Flutter & Dart Standards, Strict Analyzer, Localization & Themes |
| [03-firebase-security.md](.claude/rules/03-firebase-security.md) | Firebase Authentication, RTDB Rules & Atomic Queue Security |
| [04-android-sms.md](.claude/rules/04-android-sms.md) | Android Kotlin, MethodChannel, Toolchain & SMS Safety |
| [05-dart-standards.md](.claude/rules/05-dart-standards.md) | Pure Dart Domain Rules, Immutability, Async & Null Safety |
| [06-sms-safety.md](.claude/rules/06-sms-safety.md) | SMS Authorization, Rate Limiting, Anti-Abuse & Delivery Semantics |
| [07-testing.md](.claude/rules/07-testing.md) | Testing Pyramid, Honesty Rules & Verification Commands |
| [08-git-workflow.md](.claude/rules/08-git-workflow.md) | Safe Git Operations, No Unapproved Commits & Secret Hygiene |
| [09-documentation.md](.claude/rules/09-documentation.md) | ADRs, Stage Reports, Tracker & Synced Technical Docs |
| [10-error-handling.md](.claude/rules/10-error-handling.md) | `Result<T>`, Sealed `Failure`s, `AppException` & Safe UX Messages |
| [11-privacy.md](.claude/rules/11-privacy.md) | Data Minimization, `SensitiveDataRedactor`, UTC & PII Rules |

## 6. Specialized Skills Index (`.claude/skills/`)

- `stage-gate` — Enforce 8-stage workflow, boundaries, tracker updates, and stage reports.
- `flutter-feature` — Build Clean Architecture features with Riverpod 3 DI, GoRouter, AR/EN, and tests.
- `firebase-security` — Design and verify Auth, RTDB deny-by-default rules, ownership, and atomic claims.
- `quality-assurance` — Evidence-based Flutter, Kotlin, Firebase, concurrency, and regression QA.
- `android-sms` — Implement safe Kotlin `MethodChannel("com.sms_proxy/sms")`, permissions, and background work.
- `architecture-review` — Audit layer purity, canonical naming, dependency direction, and ADR compliance.
- `security-review` — Threat-model changes, secrets hygiene, privilege boundaries, and privacy leaks.
- `release-validation` — Pre-release checklist for signing, manifests, docs, builds, and blocked real-device gates.

## 7. Quick Architecture Reference

- **Canonical `sms_proxy_app` features (10):** `authentication`, `device_activation`, `device_approval`, `gateway_management`, `sms_queue`, `sms_delivery`, `licensing`, `administrator`, `audit_logs`, `dashboard`.
- **MethodChannel:** `com.sms_proxy/sms`.
- **SMS Queue transitions:** `queued` → `processing` → `sent` | `failed` | `retry_pending` (via Firebase `runTransaction`).
- **ADRs:** `docs/architecture/adr/ADR-0001` through `ADR-0004`.
- **Verification commands (Flutter app):**
  ```powershell
  flutter pub get
  dart format --output=none --set-exit-if-changed .
  flutter analyze
  flutter test
  ```

## 8. Communication Protocol

Before non-trivial changes:
1. State intended scope and affected files.
2. Flag risks and any stage-boundary or security impacts.

After completing a stage:
1. Update `docs/project/STAGE_TRACKER.md` and create `docs/project/STAGE_<N>_REPORT.md`.
2. Output the mandatory `STAGE REPORT` with exact executed commands, real outcomes, and remaining blockers.
3. Wait for explicit user approval before advancing.
