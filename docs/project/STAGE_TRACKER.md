# Stage Tracker — Dual-App SMS Proxy & Licensing System

> **Strict Stage Governance:** لا يتم تسجيل أي مرحلة بحالة `APPROVED` إلا بعد مراجعة المستخدم وموافقته الصريحة. لا يُسمح ببدء مرحلة جديدة قبل اعتماد المرحلة الحالية.

## Allowed Status Values

- `NOT_STARTED`
- `IN_PROGRESS`
- `BLOCKED`
- `READY_FOR_REVIEW`
- `APPROVED`
- `FAILED`

---

## Summary Table

| Stage | Name | Status | Approval Decision | Last Updated (UTC) |
|---|---|---|---|---|
| 1 | Project Creation & Environment Verification | `APPROVED` | APPROVED_BY_USER | 2026-12-25 |
| 2 | Architecture & Engineering Foundations | `APPROVED` | APPROVED_BY_USER | 2026-12-25 |
| 3 | Claude Code Rules, Skills & Governance | `APPROVED` | APPROVED_BY_USER | 2026-12-26 |
| 4 | Firebase Configuration & Security | `APPROVED` | APPROVED_BY_USER | 2026-12-26 |
| 5 | SMS Proxy Application | `BLOCKED` | LIVE_ADAPTERS_READY_SMS_BLOCKED | 2026-12-26 |
| 6 | Licensing & Device Approval | `READY_FOR_REVIEW` | PENDING_USER_APPROVAL | 2026-12-26 |
| 7 | SMS Client Application | `NOT_STARTED` | NOT_REQUESTED | 2026-12-25 |
| 8 | Integration, Testing & Documentation | `NOT_STARTED` | NOT_REQUESTED | 2026-12-25 |

---

## Stage Details

### Stage 1 — Project Creation & Environment Verification

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-25)
- **Report:** [STAGE_1_REPORT.md](STAGE_1_REPORT.md)
- **Summary:** Full environment, repository, identity, missing-files, duplicate-folder, and risk verification completed. `dart format`, `flutter analyze`, and `flutter test` passed. Approved by user to proceed to Stage 2.

---

### Stage 2 — Architecture & Engineering Foundations

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-25)
- **Report:** [STAGE_2_REPORT.md](STAGE_2_REPORT.md)
- **Summary:** Consolidated 4 empty duplicate feature folders into 10 canonical modules, added Riverpod `3.5.0`, GoRouter `18.2.1`, `flutter_localizations`, `intl 0.20.3`, built Clean Architecture core/app/shared/dashboard foundations with live Arabic RTL / English LTR and Light/Dark themes, added 18 passing tests, verified Android debug APK build with Gradle `9.3.1`/AGP `9.1.0`/Kotlin `2.4.0`/Java `17`, wrote `DATA_FLOW.md`, `DEPENDENCY_MAP.md`, `SECURITY_ARCHITECTURE.md`, and `ADR-0001`..`ADR-0004`.

---

### Stage 3 — Claude Code Rules, Skills & Governance

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-26)
- **Report:** [STAGE_3_REPORT.md](STAGE_3_REPORT.md)
- **Summary:** Upgraded `CLAUDE.md`, completed 12 governance rules (`00`..`11`), standardized 4 existing skills and created 4 new skills (`android-sms`, `architecture-review`, `security-review`, `release-validation`) with valid YAML frontmatter and 6/6 required sections. Automated checks passed with 0 errors.

---

### Stage 4 — Firebase Configuration & Security

- **Status:** `APPROVED`
- **Approval Decision:** `APPROVED_BY_USER` (2026-12-26)
- **Report:** [STAGE_4_REPORT.md](STAGE_4_REPORT.md)
- **Summary:** Live Firebase project `sms-proxy-week8-ecd23` (`europe-west1` RTDB, Locked Mode, Email/Password Auth, Admin UID seed, deployed rules), `flutterfire configure` (`google-services.json` & `firebase_options.dart` gitignored), RTDB emulator rules (`9/9 PASS` on `demo-sms-proxy`), Flutter SDK initialization (`firebase_core 5.3.0`, `firebase_auth 7.2.0`, `firebase_database 13.2.0`), `36/36` tests PASS, `app-debug.apk` PASS, and **live on-device verification on `R5CW22JTVKA` (`SM-S918U`, Android 16)** confirmed `.info/connected = true`, admin sign-in, `administrators/{uid}` read (`exists=true, active=true, role=admin`), permissions granted, SIM ready, and `specialUse` FGS running.

---

### Stage 5 — SMS Proxy Application

- **Status:** `BLOCKED` *(local Kotlin layer & live Firebase Auth/RTDB `runTransaction` adapters complete and verified; real-device SIM SMS send test remains `BLOCKED` until user designates test number & approves)*
- **Approval Decision:** `LIVE_ADAPTERS_READY_SMS_BLOCKED`
- **Reports:** [STAGE_5_LOCAL_REPORT.md](STAGE_5_LOCAL_REPORT.md) | [STAGE_5_REPORT.md](STAGE_5_REPORT.md)
- **Completed:**
  - [x] All local Stage 5 components approved previously (`LOCAL_APPROVED`: `compileSdk = 37`, `specialUse` FGS, Kotlin `SmsManager` + `MultipartDispatchTracker` + `DispatchLedgerStore`, `BootCompletedReceiver`, RTDB rules emulator `9/9 PASS`, Kotlin JUnit `5/5 PASS`)
  - [x] Implement live `authentication` feature (`AuthSession`, `AuthRepository`, `FirebaseAuthRepository`, Riverpod providers, bilingual `SignInScreen`)
  - [x] Implement live `audit_logs` feature (strict PII-free `AuditLogEntry`, `AuditLogRepository`, `FirebaseAuditLogRepository`)
  - [x] Implement live `gateway_management` feature (`GatewayInfo`, `GatewayRepository`, `GatewayMapper`, `FirebaseGatewayRepository` writing `/gateways/{id}` then `/gateway_phone_index/{phoneE164}`, `GatewayConsoleScreen` with masked phone `****XXXX` and live queue counts)
  - [x] Implement live `sms_queue` RTDB adapter (`SmsQueueMapper`, `FirebaseSmsQueueRepository` using atomic `runTransaction` for `claimNextAtomic`, `recordDispatchStarted`, `markSent`, `markFailed`, `markRetryPending`)
  - [x] Fix RTL BiDi rendering of `.info/connected` and `administrators/{uid}` paths in `FirebaseLiveDiagnosticsCard` and update status notices
  - [x] Verify `17/17` domain files pure Dart, `dart format lib test` (`73 files, 0 changed`), `flutter analyze` (0 errors, 0 warnings, 24 Flutter `3.47.x` `info`), `flutter test` (`43/43 PASS`), and `flutter build apk --debug` (`PASS`, `25.1s`)
- **Blocked (User Action Required Before Final Full Stage 5 Sign-Off):**
  - [ ] Live gateway registration test on `R5CW22JTVKA` (admin sign-in → register test gateway)
  - [ ] Real-device SMS send/receive & Arabic multipart `sentIntent` test (**awaits user-provided test destination number & explicit approval**)
  - [ ] Physical reboot recovery check (`BootCompletedReceiver`)

---

### Stage 6 — Licensing & Device Approval

- **Status:** `READY_FOR_REVIEW` *(all code, providers, bilingual UI, hidden 7-tap Admin Mode without client PIN, WhatsApp `wa.me` handoff builder, unit & widget tests, and debug APK verified; live on-device approval/license E2E remains `BLOCKED` pending user testing)*
- **Approval Decision:** `PENDING_USER_APPROVAL`
- **Report:** [STAGE_6_REPORT.md](STAGE_6_REPORT.md)
- **Completed:**
  - [x] `licensing` feature: `LicenseRecord` (30-day trial, server-time `isUsableAt`/`effectiveStatusAt`, monotonic `revision + 1`), `LicenseRepository`, `LicenseMapper`, `FirebaseLicenseRepository` (`runTransaction`), Riverpod providers
  - [x] `device_activation` feature: `DeviceRequest`, `WhatsAppActivationUriBuilder` (zero secrets, honesty notice), `DeviceActivationRepository`, `DeviceRequestMapper`, `FirebaseDeviceActivationRepository` (strict `pending` self-create), Riverpod providers, bilingual `DeviceActivationScreen` (clipboard copy via `Clipboard.setData`, no `url_launcher`)
  - [x] `device_approval` feature: `ApprovedDevice`, `DeviceApprovalRepository`, `ApprovedDeviceMapper`, `FirebaseDeviceApprovalRepository` (ordered license → device → request → PII-free audit log; safe `_auditLogId` clamping), Riverpod providers
  - [x] Hidden 7-tap `AdminModeScreen` (zero hardcoded PIN/password; denies non-admins; Firebase RTDB rules enforce authorization; tabs for Requests Approve 30d Trial / Reject, Devices Revoke, Licenses Activate / Suspend / Revoke)
  - [x] Routes `/device-activation` & `/admin`, bilingual AR RTL / EN LTR strings, home activation button & 7-tap badge gesture
  - [x] Fixed `duration` → `licenseDuration` mismatch in `AdminModeScreen`, safe `_auditLogId` length clamping in `FirebaseDeviceApprovalRepository`, and `ensureVisible` scrolling in `admin_and_activation_screens_test.dart`
  - [x] Verification: `24/24` domain files pure Dart, `dart format lib test` (`93 files, 0 changed`), `flutter analyze` (`0 errors, 0 warnings, 31 info`), `flutter test` (`54/54 PASS`), `flutter build apk --debug` (`PASS`, `24.7s`), `0` tracked secrets
- **Blocked (User Action Required for Live Verification):**
  - [ ] Live on-device test on `R5CW22JTVKA`: submit a test `pending` device request, open 7-tap Admin Mode, approve (30-day trial) / reject / revoke / suspend, and confirm RTDB rejects non-admin writes

---

### Stage 7 — SMS Client Application

- **Status:** `NOT_STARTED`
- **Remaining:** Awaits Stage 6 approval.
- **Approval Decision:** `NOT_REQUESTED`

---

### Stage 8 — Integration, Testing & Documentation

- **Status:** `NOT_STARTED`
- **Remaining:** Awaits Stage 7 approval. Real SMS & production keystore setup remain gated for Stage 8.
- **Approval Decision:** `NOT_REQUESTED`
