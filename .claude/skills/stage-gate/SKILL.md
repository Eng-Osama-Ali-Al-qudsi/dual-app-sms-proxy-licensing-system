---
name: stage-gate
description: Enforce the eight-stage project workflow, stage boundaries, approval requirements and evidence-based completion. Use before starting or completing project stages.
---

# Stage Gate Skill

1. Identify the current authorized stage.
2. Read CLAUDE.md and applicable rules.
3. Inspect current repository state.
4. Identify the requested scope.
5. Reject unauthorized stage transitions.
6. Never perform future-stage implementation.
7. Report dependencies and blockers.
8. Require user approval before declaring a stage complete.
9. Do not automatically start the next stage.

## Completion Report

Include:
- Stage number.
- Scope completed.
- Files changed.
- Commands executed.
- Verification evidence.
- Remaining blockers.
- Approval status.
