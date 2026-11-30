# Build 19 release verification — November 30, 2026

Release in progress. Build18 remains Waiting for Review for the public App Store; this beta does not replace that submission.

## Included source changes

- Required phone/Mac tours and control practice; explicit starting selection plus Continue on Mac.
- Automatic generation-capabilities check with stable inline status; reason on hover.
- Free, usage-limited Apple sign-in confirmation for AI; compact disclosure and Agree & Create action; generic chess example.
- Log in/Account marketplace navigation, no unrelated submission confirmation on AI screen.
- Compact optional diagnostics consent, blue Share button with white text; existing choice retained.
- Post18 opt-in local input traces, corrected motion/device-name privacy copy, IPv6 address display and removal of public username rename UI.

Backend region and username enforcement changes are not deployed by this binary release. No runtime compatibility or protocol version change.

## Validation

127 Swift tests passed. Owner approved the simplified Mac AI screen in local build19. Prior unsigned Mac/iPhone builds passed; release archive/export/signing evidence will be recorded below. Clean Mac, real NAT64/minimum-iOS runtime and disposable real-account deletion checks remain outstanding in the readiness audit.

Local development installs previously used build1 and were replaced by the public build18 updater; local testing was corrected to build19. Public artifacts use explicit build19 archive settings.
