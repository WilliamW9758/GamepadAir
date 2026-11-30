# Build 19 release verification — November 30, 2026

Mac, TestFlight and website release complete. Build18 remains Waiting for Review for the public App Store; this beta does not replace that submission.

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

Both release archives passed resource checks as 1.0 (19). Mac export has Developer ID Application signature, hardened runtime, and passes strict signature verification. iPhone App Store export succeeded. First upload encountered Apple upload-operation network errors before transfer; retrying the same immutable archive.

## Published Mac artifact

iPhone upload retry succeeded; Apple finished processing build19. Mac notarization completed and export/staple/Gatekeeper/DMG verification passed. Published beta19 DMG downloaded from GitHub and SHA256 matched `855e34227706feec755069b9fc7ec77beaeb8123eef623b8bace31d88e509ea2`. Signed Sparkle19 feed generated with existing production key, only after the asset was available. No fresh auto-update install from18 was performed in this release pass.

## TestFlight availability

Submitted build19 for external beta review with Friends and PublicTesters assigned and automatic tester notification enabled. App Store Connect PublicTesters Builds visibly confirmed **1.0 (19) — Testing**, expires in 90 days. Export compliance saved for Apple OS encryption only; What to Test includes the matching Mac19 download and regression checks. Public link remains https://testflight.apple.com/join/ZaVJEpX3. Proof: `docs/release-proof/testflight-build19-testing.jpg`.

GitHub beta19 release, root README and signed production updater feed are published. Public App Store build18 submission was not changed.

## Website

Website owner published build19 to the existing Cloudflare Pages project and verified gamepadair.com, www.gamepadair.com and gamepad-air.pages.dev over HTTPS: two Mac19 download links, two PublicTesters links, two beta19 release-note links and matching19 instructions on each. Both download destinations returned HTTP200. Published ZIP and website README updated. No DNS/backend/App Store submission changes.
