---
name: firebase-security
description: Design and verify Firebase Authentication and Realtime Database security rules, ownership validation, device approval, licensing authorization, and atomic SMS queue claiming.
---

# Firebase Security Engineering

## When to Use
Use in Stage 4 and beyond whenever creating, modifying, or reviewing Firebase Authentication flows, `firebase_rtdb_rules.json`, `firebase_rtdb_seed.json`, licensing authorization, device approval rules, or `sms_queue` transactions.

## Execution Steps
1. Read `docs/architecture/SECURITY_ARCHITECTURE.md`, `.claude/rules/03-firebase-security.md`, and `.claude/rules/11-privacy.md`.
2. Verify Firebase CLI / emulator availability; mark live Console actions `BLOCKED` if external access, project creation, or admin UID is missing.
3. Enforce **Locked Mode** (deny by default) as the baseline in `firebase_rtdb_rules.json`.
4. Separate authentication (`auth != null`) from authorization (admin role, resource ownership, approved device, active license).
5. Protect privileged writes so clients cannot self-assign admin roles, approve their own devices, alter license status/expiration, or set queue status to `sent`.
6. Validate every write payload: required fields, types, lengths, allowed enum values, and server timestamps (`now`).
7. Protect SMS queue state transitions (`queued` → `processing` → `sent` | `failed` | `retry_pending`) and implement atomic claiming via `runTransaction` with `claim_token`, `claimed_at`, and `processing_attempts`.
8. Review `.gitignore` and repo files to confirm zero leaked service account keys, passwords, or hardcoded admin UIDs.

## Success Criteria
- Deny-by-default rules cover every top-level RTDB path (`users`, `administrators`, `gateways`, `device_requests`, `devices`, `licenses`, `sms_queue`, `audit_logs`).
- Unauthorized and privilege-escalation attempts are explicitly rejected by rules tests.
- Atomic transaction claiming prevents two workers from claiming the same queued message concurrently.
- Zero secrets or fabricated UIDs/configs exist in source control.

## Failure Criteria
- Open `.read: true` / `.write: true` rules or missing ownership checks.
- Relying on client-side UI hiding instead of server-side rules.
- Claiming live Rules deployment or security verification without executed emulator/live evidence.
- Hardcoding admin passwords or committing service account keys.

## Verification Tests
Execute both positive (authorized) and negative (unauthorized) tests covering:
- Unauthenticated read/write denial.
- Cross-user message and device access denial.
- Self-approval of device request denial.
- Unauthorized license creation/modification/extension denial.
- Client attempt to mark `sms_queue` item as `sent` denial.
- Invalid schema/field/type write denial.
- Concurrent `runTransaction` claim race (exactly one winner).
- Duplicate request handling and stale claim recovery.

## Handoff Report
Include rules/seed files modified, schema paths reviewed, exact emulator/test commands run, PASS/FAIL/BLOCKED/NOT TESTED matrix for every authorization case, and any pending Firebase Console manual actions.
