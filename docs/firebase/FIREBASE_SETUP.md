# Firebase Setup Guide (User Action Checklist)

> **Important Security Notice:** Do **NOT** paste passwords, private keys, or service account JSON files into chat or commit them to Git.

All local Firebase artifacts are prepared in `firebase/`. Complete the steps below in order to unblock live Stage 4 verification.

---

## Step 1 — Create Firebase Project (Firebase Console)
1. Sign in to https://console.firebase.google.com/ with your account.
2. Create a new project (e.g., `dual-sms-proxy-prod` or your chosen ID).
3. Inside **Project settings**, note your real **Project ID**.

## Step 2 — Register Android App (`sms_proxy_app`)
1. Add an Android app with exact package name: **`com.oqdigital.sms_proxy_app`** (do NOT change it).
2. Download `google-services.json` and place it locally at:
   `sms_proxy_app/android/app/google-services.json`
3. *(Stage 7 later)* Register a separate Android app for `sms-client` when initialized.

## Step 3 — Enable Authentication
1. Go to **Build → Authentication → Sign-in method**.
2. Enable **Email/Password**.
3. Under **Users**, click **Add user** and create the administrator account using a strong password stored in your password manager.
4. Copy the administrator's real **UID** (you will need this UID — NOT the password).

## Step 4 — Create Realtime Database in Locked Mode
1. Go to **Build → Realtime Database → Create Database**.
2. Choose your preferred region.
3. Select **Start in locked mode**.
4. Note the database URL.

## Step 5 — Install Local CLIs (PowerShell)
```powershell
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
```
*(Ensure `%LOCALAPPDATA%\Pub\Cache\bin` is in your `PATH` if calling `flutterfire` directly.)*

## Step 6 — Link Local Project & Replace Admin UID Placeholder
1. Copy `firebase/.firebaserc.example` to `firebase/.firebaserc` (gitignored) and replace `REPLACE_WITH_REAL_FIREBASE_PROJECT_ID` with your real Project ID.
2. In your local seed copy (do NOT commit real UIDs if keeping repo generic), replace `REPLACE_WITH_REAL_ADMIN_UID` in `firebase_rtdb_seed.json` with the real admin **UID** from Step 3.

## Step 7 — Run Local Rules Emulator Tests (Recommended Before Deploy)
```powershell
cd firebase
npm install
npm run test:rules
```
Confirm all tests print `PASS` and `ALL ... FIREBASE RTDB RULES TESTS PASSED`.

## Step 8 — Import Seed & Deploy Rules
1. Import the prepared seed JSON via **Realtime Database → Data → Import JSON** (with your real admin UID replaced).
2. Deploy rules from PowerShell:
```powershell
cd firebase
firebase deploy --only database
```
3. Verify in **Realtime Database → Rules** that the published rules match `firebase/firebase_rtdb_rules.json` and root `.read`/`.write` are `false`.

## Step 9 — Generate `firebase_options.dart` (When Ready for Stage 5 Integration)
```powershell
cd sms_proxy_app
flutterfire configure --platforms=android
```

## Git Tracking Policy (`.gitignore`)
- **NEVER commit:** `serviceAccount*.json`, `firebase-adminsdk*.json`, `.env`, `*.jks`, `*.keystore`, `key.properties`, `firebase/.firebaserc`.
- **Policy decision for team:** Decide whether `google-services.json` and `firebase_options.dart` stay untracked locally (safer for private/public repo hygiene — currently ignored in root `.gitignore` pending confirmation).

## What to Send Back to Unblock Stage 4
After completing Steps 1–8, confirm:
1. Firebase project created & Email/Password Auth enabled (`yes/no`).
2. `google-services.json` placed locally (`yes/no` — do NOT paste contents/secrets).
3. Admin UID seeded in live RTDB (`yes/no` — do NOT paste password).
4. `npm run test:rules` output summary.
5. `firebase deploy --only database` output summary.
