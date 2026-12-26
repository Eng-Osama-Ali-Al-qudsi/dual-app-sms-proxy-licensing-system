---
name: stage-gate
description: Enforce the eight-stage project workflow, stage boundaries, approval requirements, STAGE_TRACKER.md updates, and evidence-based completion. Use before starting or completing project stages.
---

# Stage Gate Skill

## When to Use
Use at the start and end of every project stage (Stages 1–8), or whenever a request touches deliverables outside the currently authorized stage.

## Execution Steps
1. Read `CLAUDE.md`, `docs/project/STAGE_TRACKER.md`, and `.claude/rules/00-workflow.md`.
2. Confirm the target stage is explicitly authorized by the user; reject or escalate any unauthorized jump into future stages.
3. Inspect `git status --short` and current repository state before making changes.
4. Execute only in-scope deliverables; mark external/manual/physical-device tasks `BLOCKED` instead of simulating completion.
5. Run all required verification tests and capture real command outputs and exit codes.
6. Update `docs/project/STAGE_TRACKER.md` and create `docs/project/STAGE_<N>_REPORT.md`.
7. Set the stage status to `READY_FOR_REVIEW` (never `APPROVED` without explicit user approval).
8. Stop and present the mandatory `STAGE REPORT` without starting the next stage.

## Success Criteria
- Zero premature future-stage implementation and zero unauthorized file deletions.
- `STAGE_TRACKER.md` and `STAGE_<N>_REPORT.md` match actual repository state and executed evidence.
- Explicit honest statuses (`PASS`, `FAIL`, `BLOCKED`, `NOT TESTED`).

## Failure Criteria
- Automatically advancing to the next stage before user approval.
- Marking a stage `APPROVED` unilaterally.
- Running `git commit` without explicit user permission.
- Claiming unverified builds, deployments, or real-device tests passed.

## Verification Tests
- Verify `git status --short` shows only intended changes and zero leaked secrets.
- Verify all stage-specific checks passed (e.g., Flutter format/analyze/test, Gradle build, Rules tests, or governance validation as applicable).
- Verify no tracked/untracked stage report claims results lacking executed evidence.

## Handoff Report
Include: Stage number & name, Status (`READY_FOR_REVIEW` / `BLOCKED`), Completed Tasks, Files Created/Modified/Removed, Packages Added, Tests Executed, Test Results, Security Review, Blocked Tasks, Remaining Issues, and Next Stage (not started).
