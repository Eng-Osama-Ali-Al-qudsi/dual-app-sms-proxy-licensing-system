# 03 - Firebase Security Rules

- Firebase Realtime Database starts in Locked Mode.
- Deny access by default.
- Grant only explicitly required permissions.
- Validate ownership and authentication.
- Never rely on client-side role checks alone.
- Never permit clients to approve their own devices.
- Protect administrator privileges.
- Validate all required fields and data types.
- Protect queue state transitions.
- Use atomic transactions for queue claiming.
- Test both authorized and unauthorized access.
- Never commit Firebase secrets or private service credentials.
