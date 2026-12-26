# STAGE 6 REPORT — Licensing & Device Approval

**Stage:** 6 — Licensing & Device Approval  
**Status:** `READY_FOR_REVIEW` (`PENDING_USER_APPROVAL`)  
**Date (UTC):** 2026-12-26  
**Repository:** `dual-app-sms-proxy-licensing-system` (`sms_proxy_app` only; `sms-client` untouched)

---

## 1. Completed Tasks

- **Licensing (`features/licensing/`):**
  - Implemented pure domain entity `LicenseRecord` supporting `trial` (30 days via `AppConstants.trialLicenseDurationDays`), `active`, `expired`, `suspended`, and `revoked`, device- and product-binding, monotonic `revision`, and server-timestamp comparison (`isUsableAt` / `effectiveStatusAt` — never relying on device clock alone for security enforcement).
  - Implemented `LicenseRepository`, `LicenseMapper`, and `FirebaseLicenseRepository` enforcing monotonic `revision + 1` via Firebase `runTransaction`.
  - Fixed map key casting in `FirebaseLicenseRepository.updateLicenseStatus` to safely copy arbitrary `Map` entries into `Map<String, Object?>`.
  - Wired Riverpod providers (`licenseRepositoryProvider`, `allLicensesStreamProvider`).
- **Device Activation Without SMS (`features/device_activation/`):**
  - Implemented `DeviceRequest`, `ActivationChannel` (`whatsapp` / `phone` / `manual`), `DeviceRequestStatus` (`pending` / `approved` / `rejected`), `DeviceActivationRepository`, `DeviceRequestMapper`, and `FirebaseDeviceActivationRepository` (self-creates strictly `status: "pending"` with zero reviewer fields).
  - Implemented `WhatsAppActivationUriBuilder` generating `https://wa.me/{digits}?text=...` containing only request identifiers (`request_id`, `device_id`, `product_id`) with zero secrets or SMS contents.
  - Built bilingual `DeviceActivationScreen` (Material 3, AR RTL / EN LTR, masked contact phones, clipboard copy via `Clipboard.setData` without adding `url_launcher`) displaying an explicit honesty notice that creating/copying a WhatsApp link does not prove sending, delivery, or approval.
- **Device Approval (`features/device_approval/`):**
  - Implemented `ApprovedDevice`, `DeviceApprovalStatus`, `DeviceApprovalRepository`, `ApprovedDeviceMapper`, and `FirebaseDeviceApprovalRepository` following strict RTDB `.validate` write order:
    1. Issue `/licenses/{licenseId}` first.
    2. Write `/devices/{deviceId}` referencing `license_id`.
    3. Transition `/device_requests/{requestId}` from `pending` → `approved`.
    4. Append PII-free `/audit_logs/{logId}` entry.
  - Fixed `RangeError` risk by replacing `.substring(0, 32)` calls with safe `_auditLogId` sanitization and upper-bound clamping (`<= 128` chars).
- **Hidden Admin Mode (`features/administrator/`):**
  - Built `AdminModeScreen` reachable via a **7-tap UX gesture** on the stage badge in `FoundationHomeScreen`.
  - **Zero hardcoded PIN, password, or client-side secret.** Denies unauthenticated users (prompts sign-in) and non-admin users (explicit Access Denied screen noting Firebase RTDB rules enforce authorization).
  - Provides 3 tabs for active admins:
    1. **Requests:** Approve with 30-day `trial` license or Reject with reason dialog.
    2. **Devices:** Revoke approved devices.
    3. **Licenses:** Activate / Suspend / Revoke with monotonic `revision + 1` transactions.
- **Routing & Localization:**
  - Added `/device-activation` and `/admin` to `AppRoutes` and `goRouterProvider`.
  - Added complete Arabic RTL and English LTR localization strings in `AppLocalizations`.
  - Added Device Activation button and 7-tap hidden Admin Mode entry to `FoundationHomeScreen`.
- **Bug Fix During Verification:**
  - Fixed named argument mismatch in `AdminModeScreen._approveRequest` (`duration` → `licenseDuration`).
  - Added `ensureVisible` before tapping/asserting scrolled widgets in `admin_and_activation_screens_test.dart`.

---

## 2. Files Created

- `sms_proxy_app/lib/src/features/licensing/domain/entities/license_record.dart`
- `sms_proxy_app/lib/src/features/licensing/domain/repositories/license_repository.dart`
- `sms_proxy_app/lib/src/features/licensing/data/models/license_mapper.dart`
- `sms_proxy_app/lib/src/features/licensing/data/repositories/firebase_license_repository.dart`
- `sms_proxy_app/lib/src/features/licensing/presentation/providers/licensing_providers.dart`
- `sms_proxy_app/lib/src/features/device_activation/domain/entities/device_request.dart`
- `sms_proxy_app/lib/src/features/device_activation/domain/services/whatsapp_activation_uri_builder.dart`
- `sms_proxy_app/lib/src/features/device_activation/domain/repositories/device_activation_repository.dart`
- `sms_proxy_app/lib/src/features/device_activation/data/models/device_request_mapper.dart`
- `sms_proxy_app/lib/src/features/device_activation/data/repositories/firebase_device_activation_repository.dart`
- `sms_proxy_app/lib/src/features/device_activation/presentation/providers/device_activation_providers.dart`
- `sms_proxy_app/lib/src/features/device_activation/presentation/screens/device_activation_screen.dart`
- `sms_proxy_app/lib/src/features/device_approval/domain/entities/approved_device.dart`
- `sms_proxy_app/lib/src/features/device_approval/domain/repositories/device_approval_repository.dart`
- `sms_proxy_app/lib/src/features/device_approval/data/models/approved_device_mapper.dart`
- `sms_proxy_app/lib/src/features/device_approval/data/repositories/firebase_device_approval_repository.dart`
- `sms_proxy_app/lib/src/features/device_approval/presentation/providers/device_approval_providers.dart`
- `sms_proxy_app/lib/src/features/administrator/presentation/screens/admin_mode_screen.dart`
- `sms_proxy_app/test/unit/stage6_licensing_and_activation_test.dart`
- `sms_proxy_app/test/widget/admin_and_activation_screens_test.dart`
- `docs/project/STAGE_6_REPORT.md`

## 3. Files Modified

- `sms_proxy_app/lib/src/app/router/app_routes.dart`
- `sms_proxy_app/lib/src/app/router/app_router.dart`
- `sms_proxy_app/lib/src/app/localization/app_localizations.dart`
- `sms_proxy_app/lib/src/features/dashboard/presentation/screens/foundation_home_screen.dart`
- `docs/project/STAGE_TRACKER.md`

*(Note: `git status --short` also reflects uncommitted Stage 4 closure and Stage 5 live adapter edits made prior to Stage 6; no `git commit` was executed.)*

## 4. Files Removed

- None.

## 5. Packages Added

- None. Used Flutter SDK `Clipboard.setData` instead of adding `url_launcher` to avoid extra Android plugin compatibility risk with AGP `9.1.1`.

---

## 6. Verification Commands & Exact Results

| Check | Command | Result |
|---|---|---|
| Domain Purity | PowerShell scan across `lib/src/features/**/domain/*.dart` | **PASS** — `24` files checked, `0` violations |
| Format | `dart format lib test` / `dart format --output=none --set-exit-if-changed lib test` | **PASS** — `93 files (0 changed)` |
| Analyze | `flutter analyze` | **PASS (0 errors, 0 warnings)** — `31 info` (Flutter `3.47.x` `material.dart` / `Global*Localizations` deprecation notices only) |
| Unit & Widget Tests | `flutter test` | **PASS** — `54/54` tests passed (`EXIT=0`) |
| Debug APK Build | `flutter build apk --debug` | **PASS** — `app-debug.apk` built in `24.7s` (`EXIT=0`) |
| Secret Scan | `git ls-files` + `git status --short --ignored` | **PASS** — `0` tracked secret files; `google-services.json` and `firebase_options.dart` confirmed gitignored (`!!`) |

### Warnings Observed (Unmodified)
- Flutter `3.47.2` `info` deprecations (`package:flutter/material.dart` → `package:material_ui/material_ui.dart`, `GlobalMaterialLocalizations`, `GlobalCupertinoLocalizations`). Not migrated unprompted.
- Gradle build warnings that AGP `9.1.1` / Kotlin `2.4.10` support will soon be dropped (upgrade recommended to `>= 9.3.1` / `>= 2.4.20`).
- `git status --ignored` printed `Filename too long` warnings only inside `sms_proxy_app/build/.../.transforms/...` (generated Gradle cache).

---

## 7. Security Review

- **No Hidden-UI Security:** Admin Mode 7-tap entry is purely a UX shortcut; non-admins are blocked both in the UI and strictly by Firebase RTDB rules (`root.child('administrators').child(auth.uid).child('active').val() == true`).
- **No Client-Side Self-Approval:** `FirebaseDeviceActivationRepository.submitRequest` writes `status: "pending"` without `reviewed_by`/`reviewed_at`.
- **Server-Time License Checks:** `LicenseRecord.isUsableAt(serverNowUtc)` and RTDB rules (`now`) prevent device-clock tampering.
- **Monotonic Revisioning:** License updates use `runTransaction` incrementing `revision = currentRev + 1`.
- **PII Protection:** Contact phones are masked in UI (`SensitiveDataRedactor.maskPhone`), `audit_logs` records contain zero message bodies or phone numbers, and WhatsApp `wa.me` URIs contain only `request_id`, `device_id`, and `product_id`.
- **No SMS Sent:** Zero real SMS messages were triggered.

---

## 8. Blocked Tasks (Require User Action)

1. **Stage 5 Real SMS Send Test (still `BLOCKED`):** Requires user-provided approved test destination phone number and explicit permission to send a real SMS on `R5CW22JTVKA`.
2. **Stage 6 Live Device End-to-End Check (`NOT TESTED` on live RTDB yet):**
   - Sign in with a non-admin account (or test user) on `R5CW22JTVKA`, submit a test request via `تفعيل الجهاز`, copy the `wa.me` link, and confirm `/device_requests/{id}` is `pending`.
   - Confirm the non-admin account sees `غير مصرح بالوصول` in 7-tap Admin Mode and cannot approve itself.
   - Sign in with the Admin account, open 7-tap Admin Mode, approve the request (30-day trial), verify `/licenses/{id}` (`revision: 1`), `/devices/{id}` (`approved`), `/device_requests/{id}` (`approved`), and `/audit_logs/{id}` in Firebase Console.
   - Test Suspend / Revoke on the license and Revoke on the device.

---

## 9. Remaining Risks

- **R-07:** Release signing still uses the debug keystore (`ADR-0004`, deferred to Stage 8).
- **R-15 / R-16:** Flutter `3.47.x` `material_ui` deprecation `info` notices and upcoming AGP/Kotlin minimum version warnings.
- **R-19:** Kotlin native unit test coverage currently covers `MultipartDispatchTracker.kt` (`5/5 PASS`) only.
- **R-22:** `dart format .` crashes on Windows long paths inside `build/`; always run `dart format lib test`.
- **Partial Approval Atomicity:** `FirebaseDeviceApprovalRepository.approveRequest` executes 4 sequential RTDB writes (license → device → request → audit log) rather than a single multi-path atomic update because RTDB `.validate` rules check `root.child('licenses').child(...)` before `/devices` accepts `license_id`. If step 2 or 3 fails mid-way, an orphaned `licenses/{id}` record can remain for admin cleanup. Documented for Stage 8 hardening/cleanup consideration.

---

## 10. Next Stage

**Stage 7 — SMS Client Application (`sms-client`)** — **NOT STARTED**. Awaits explicit user review and approval of Stage 6 before proceeding.
