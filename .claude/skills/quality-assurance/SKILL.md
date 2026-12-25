---
name: quality-assurance
description: Perform evidence-based Flutter, Kotlin, Firebase, integration and regression testing without changing unrelated implementation.
---

# Quality Assurance

1. Read project requirements.
2. Inspect current implementation.
3. Identify test scope and risks.
4. Run existing relevant tests.
5. Add missing tests only within authorized scope.
6. Test success and failure paths.
7. Test permission denial and network failures.
8. Test duplicate requests and concurrency.
9. Verify application build.
10. Record exact commands and outputs.

Never:
- Claim tests passed without running them.
- Suppress failures.
- Replace real tests with mocks and claim full integration.
- Claim real SMS works without a physical-device test.
- Claim Firebase security works without rules testing.

Report:
- PASS
- FAIL
- BLOCKED
- NOT TESTED

Include evidence for each result.
