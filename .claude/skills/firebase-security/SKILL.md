---
name: firebase-security
description: Design and verify Firebase Authentication and Realtime Database security, device approval, licensing authorization and atomic queue operations.
---

# Firebase Security Engineering

- Use deny-by-default authorization.
- Separate authentication from authorization.
- Verify user identity and resource ownership.
- Protect administrator operations.
- Prevent self-approval of devices.
- Validate database paths and payloads.
- Define explicit queue state transitions.
- Use runTransaction for atomic queue claiming.
- Prevent duplicate processing and unauthorized state changes.
- Consider concurrent clients and transaction retries.
- Never trust client-side security decisions.
- Never expose admin credentials.

Testing must include:
- Unauthenticated access.
- Unauthorized user access.
- Device ownership violations.
- Unauthorized approval attempts.
- Invalid license states.
- Concurrent queue claims.
- Duplicate processing attempts.

Never claim security is verified without executed tests.
