# Stage 4 Report — Firebase Configuration & Security

**Date (UTC):** 2026-12-26  
**Stage:** 4 — Firebase Configuration & Security  
**Status:** `BLOCKED` *(Local artifacts and static checks completed; live Firebase project, CLI/emulator execution, Admin UID seeding, and Rules deployment require user action)*  
**Preserved Android Identity:** `com.oqdigital.sms_proxy_app` (unchanged)  
**Git Commit:** Not executed (awaiting user permission)

---

## 1. Completed Local Tasks

1. **Environment Check:**
   - Verified `firebase` CLI: `NOT_INSTALLED`
   - Verified `flutterfire` CLI: `NOT_INSTALLED`
   - Verified `google-services.json` and `firebase_options.dart`: none present.
2. **Realtime Database Rules & Schema (`firebase/`):**
   - Created deny-by-default `firebase_rtdb_rules.json` covering 9 nodes:
     `administrators`, `users`, `gateways`, `gateway_phone_index`, `device_requests`, `devices`, `licenses`, `sms_queue`, `audit_logs`.
   - Enforced root Locked Mode (`.read: false`, `.write: false`), strict `$other: { ".validate": false }`, server-authoritative timestamps (`now`), admin-only `administrators`/`licenses`/`devices` approval writes, monotonic license `revision` (`+1`), `sms_queue` atomic claiming transitions (`queued`/`retry_pending` → `processing` → `sent`/`failed`/`retry_pending`), `processing_attempts` integrity (`0..5`), stale claim lease recovery (`> 120000 ms`), immutable queued payloads, and append-only PII-free `audit_logs` (rejects `message_body`).
   - Created `firebase_rtdb_seed.json` using explicit placeholder `REPLACE_WITH_REAL_ADMIN_UID` (zero invented UIDs or passwords).
   - Created `firebase.json` (emulator ports `9099`/`9000`/`4000`), `.firebaserc.example`, `package.json`, and `database.rules.test.mjs` (full emulator rules test suite).
3. **Secret Hygiene (`.gitignore`):**
   - Updated root `.gitignore` to ignore `**/.firebaserc`, `firebase/node_modules/`, `**/google-services.json`, and `**/firebase_options.dart`.
4. **Documentation (`docs/firebase/`):**
   - Created `DATABASE_SCHEMA.md` (fields, types, indexes, UTC rules, retention recommendations).
   - Created `SECURITY_RULES.md` (threat-to-rule mapping, trade-offs, emulator test matrix).
   - Created `FIREBASE_SETUP.md` (step-by-step user checklist without asking for passwords).
5. **Local Verification:**
   - Parsed all 5 JSON files via Node.js.
   - Executed automated rules invariants audit (Locked Mode, zero unconditional `true`, all 9 collections + `$other: false`, disabled client writes on `administrators`, forbidden `message_body` in `audit_logs`, seed placeholder check).
   - Checked JS syntax of `database.rules.test.mjs` via `node --check`.
   - Ran secret pattern scan across `firebase/` and `docs/firebase/`.

---

## 2. Files Inventory

### Created
- `firebase/firebase_rtdb_rules.json`
- `firebase/firebase_rtdb_seed.json`
- `firebase/firebase.json`
- `firebase/.firebaserc.example`
- `firebase/package.json`
- `firebase/database.rules.test.mjs`
- `docs/firebase/DATABASE_SCHEMA.md`
- `docs/firebase/SECURITY_RULES.md`
- `docs/firebase/FIREBASE_SETUP.md`
- `docs/project/STAGE_4_REPORT.md`

### Modified
- `.gitignore`
- `docs/project/STAGE_TRACKER.md`

### Removed
- None.

### Packages Added
- None installed in `sms_proxy_app` (Firebase Flutter packages deferred until project config is ready).
- Defined devDependencies in `firebase/package.json` (`@firebase/rules-unit-testing`, `firebase`) — **not installed yet** pending Firebase CLI/emulator setup.

---

## 3. Verification Results

| Check | Exit Code | Result |
|---|---|---|
| JSON syntax validation (5 files) | `0` | **PASS** |
| Rules static invariants audit (Locked Mode, `$other: false`, no open rules, admin/audit protections, seed placeholder) | `0` | **PASS** (`TOTAL_ERRORS: 0`) |
| `node --check firebase/database.rules.test.mjs` | `0` | **PASS** |
| Secret pattern scan (`firebase/` & `docs/firebase/`) | `0` | **PASS** (`0` hits) |
| Firebase RTDB Emulator rules tests (`npm run test:rules`) | N/A | **`BLOCKED`** (`firebase` CLI & `node_modules` not installed) |
| Live Firebase Rules deployment (`firebase deploy --only database`) | N/A | **`BLOCKED`** (requires user Firebase login/project) |
| Live Seed import & Admin UID provisioning | N/A | **`BLOCKED`** (requires user Firebase Console access) |

---

## 4. Security Review
- Zero secrets, API keys, passwords, service accounts, or fabricated UIDs exist in the repo.
- Root RTDB rules default to deny-all; privilege escalation, self-approval, license tampering, client-forged `sent`, and `audit_logs` PII injection are explicitly blocked by rules logic.
- **Honest Caveat:** Static checks cannot replace live Firebase RTDB Emulator execution. Do **not** treat rules as runtime-verified until `npm run test:rules` passes!
- Noted design trade-off: `gateway_phone_index/$phoneKey` allows authenticated single-key lookups to support `connectByPhone` while keeping `gateways/` listing admin-only; recommend App Check / rate limiting for production.

---

## 5. Blocked Tasks (Exact User Actions Required)

See [FIREBASE_SETUP.md](../firebase/FIREBASE_SETUP.md) for the full checklist:
1. Create a real Firebase project and register Android app `com.oqdigital.sms_proxy_app`.
2. Download `google-services.json` locally to `sms_proxy_app/android/app/google-services.json`.
3. Enable **Email/Password** Authentication and create the Admin user (record the real **UID** — do NOT share the password).
4. Create Realtime Database in **Locked Mode**.
5. Install CLIs: `npm install -g firebase-tools`, `dart pub global activate flutterfire_cli`, `firebase login`.
6. Create local `firebase/.firebaserc` (from `.firebaserc.example`) and run `cd firebase && npm install && npm run test:rules`.
7. Import seed JSON (with real Admin UID replacing `REPLACE_WITH_REAL_ADMIN_UID`) and deploy rules (`firebase deploy --only database`).
8. Report confirmation back (no passwords or service account JSON in chat!).
