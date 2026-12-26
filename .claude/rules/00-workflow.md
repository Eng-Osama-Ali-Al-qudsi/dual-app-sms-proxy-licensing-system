# 00 - Stage Governance & Workflow

- Work exclusively on the currently authorized stage recorded in `docs/project/STAGE_TRACKER.md`.
- Follow the 8 stages strictly in order:
  1. Project Creation & Environment Verification
  2. Architecture & Engineering Foundations
  3. Claude Code Rules, Skills & Governance
  4. Firebase Configuration & Security
  5. SMS Proxy Application
  6. Licensing & Device Approval
  7. SMS Client Application
  8. Integration, Testing & Documentation
- Do not skip, merge, or automatically advance stages.
- Never interpret an inspection request as permission to modify files or start a later stage.
- Never implement future-stage features prematurely (documentation/design references are allowed when scoped).
- Allowed tracker statuses: `NOT_STARTED`, `IN_PROGRESS`, `BLOCKED`, `READY_FOR_REVIEW`, `APPROVED`, `FAILED`.
- Only set `APPROVED` after explicit user approval.
- Mark external/manual tasks `BLOCKED` instead of bypassing or simulating them:
  Firebase Console sign-in, project creation, admin account/UID provisioning, live Rules deployment, live Seed import, physical-device setup, runtime SMS permission grant, real SMS send/receive tests.
- Never ask the user to paste passwords or private keys into chat.
- Preserve all existing working files; document any conflict before proceeding.
