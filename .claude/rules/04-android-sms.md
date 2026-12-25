# 04 - Android SMS and Kotlin Rules

- Keep the MethodChannel name exactly:
  com.sms_proxy/sms
- Implement native SMS operations in Kotlin.
- Validate every native method argument.
- Handle permission denial and platform exceptions.
- Do not send SMS without an authorized request.
- Do not use dataSync as a foreground service type.
- Respect current Android SMS and background execution policies.
- Do not assume background execution is unrestricted.
- Test on a real device before declaring real SMS functionality verified.
- Physical device tests remain BLOCKED until user approval and execution.
