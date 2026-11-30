# App Store readiness — November 29, 2026

Scope: iPhone 1.0 build18 submitted through App Store Connect, plus the separate Developer ID Mac companion and online service that reviewers need to test it. This is a source/configuration and release-evidence audit, not a guarantee of Apple approval or legal clearance.

## Distribution status

- Build18 is Testing in PublicTesters; Friends also assigned. Automatic tester notification selected.
- Mac18 DMG is signed, notarized, public, and referenced by the signed updater feed.
- Website18 deployed on root, www and pages.dev; links verified against the public artifacts.
- App Store draft updated: current description and review notes, website URL, copyright, Utilities category, subtitle, build18, calculated 4+ rating, free price and 174 territories excluding mainland China. Manual release retained.
- Owner confirmed personal non-commercial project. DSA non-trader declaration completed; Apple shows Active.
- **Public App Store review not submitted.** Apple’s Add for Review validation explicitly reports two missing items: an iPhone Dynamic Island (medium display) screenshot and content-rights information. Both remain unfinished. Do not treat beta approval as App Store approval.

## Guideline coverage

Reviewed the full [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) and the product-specific surfaces below. The five guideline families are covered; irrelevant subsections are grouped rather than represented as tested product features.

| Family | App evidence and result |
| --- | --- |
| 1 — Safety | Marketplace submissions/revisions are moderated before publication. Report/block routes and creator suspension exist. There is no messaging, social feed, medical advice, gambling, or physical-safety guidance. Marketplace username changes can currently change a live creator caption without another moderation decision; harden this before broad marketplace growth. |
| 2 — Performance | Release archives/resource checks passed. 127 Swift and 167 backend tests passed in build18 verification. Owner tested USB/Wi-Fi/Bluetooth gameplay and reconnection. JSON layouts are validated data rather than executable plugins. iPhone uses Apple frameworks. Reviewer instructions now include the actual signed Mac download and disconnected editing. Screenshots are still missing. Clean-machine permission/setup, IPv6-only networking and minimum-iOS regression evidence are incomplete. |
| 3 — Business | Current app has no purchases, subscriptions, advertisements or paid AI credits. Core use and browsing do not require an account. Free price configured. Reassess purchase rules before monetization; no paid agreement was accepted during this audit. |
| 4 — Design | iPhone provides real touch control and local editing; it is not a thin web wrapper. It requires the Mac for gameplay, which is prominent in listing/review notes. Optional Sign in with Apple exists only on Mac. No game streaming, mini-app marketplace, widgets, keyboard extension, VPN, or browser engine. Mac companion remains outside the Mac App Store; its virtual HID output and Sparkle updater are not claimed to satisfy Mac App Store sandbox/distribution requirements. |
| 5 — Legal/privacy | iPhone diagnostics are opt-in and manifest/disclosures match three unlinked analytics categories. Mac has a separate manifest for signed-in account/content features, Keychain credentials, and account deletion. Optional prompt retention is separate and off by default. Provider-neutral marketing does not remove the specific third-party recipient from privacy materials. Content-rights owner confirmation is pending; no trademark clearance is claimed. |

## Corrections completed in source after the build18 archive

These are **not retroactively included in the uploaded binary**:

- AI creation notice uses “third-party AI provider,” with a direct privacy-policy link. Policy retains the current recipient and data details.
- Motion permission text describes the layout-configured activation control, rather than incorrectly requiring RT/R2.
- Discovery privacy wording now accurately describes a configured display name or the operating system's device name.
- Local Mac input-trace recording is off by default, with an explicit General → Diagnostics toggle and explanation. Previously it automatically recorded the app's generated input, not physical keyboard typing. Existing log retention remains bounded to five minutes / 512 KB. Privacy text distinguishes through-build18 behavior from subsequent builds.
- Validation: 127 Swift tests passed; MacGamepad-HID Gamepad configuration and PhoneGamepad Release simulator configuration built successfully with signing disabled. Permission-string change does not require new runtime behavior. A new signed binary is needed to ship these corrections.

## Additional pre-public verification / service hardening

1. Obtain current iPhone screenshots in Apple's accepted dimensions; do not upload Mac previews as iPhone screenshots or manufacture UI states.
2. Confirm content redistribution rights and complete the Apple declaration.
3. Test a fresh Mac installation and a DNS64/NAT64 network. Bonjour/Network.framework paths exist; an IPv4-only display label is not proof the underlying transport is IPv4-only. [Apple IPv6 guidance](https://developer.apple.com/support/ipv6/)
4. Add reviewed-name handling or equivalent protection for changing a public creator username. Existing layout review alone does not cover this rename path.
5. Enforce the AI service's supported-region rules separately from the broadly distributed local controller app. The current backend lacks a verified geographic gate; a U.S. server alone is insufficient. Region handling must follow the current provider policy, with safe behavior when the provider changes. [Current provider regional policy](https://www.anthropic.com/legal/supported-regions)
6. Revalidate the complete account-deletion flow, including upstream Apple authorization guidance for the Cognito integration. Current code queues Cognito/data deletion and hides the creator immediately; it does not pretend to possess Apple's upstream refresh token. [Apple account deletion guidance](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)

## Submission recommendation

Prepare the next signed candidate with the source corrections, finish screenshots and rights, and submit with manual release once the remaining verification is complete. Manual release allows Apple to finish review before we choose the public launch date. Do not make an unsupported “works with every game” claim, or present companion-only AI/publishing as an iPhone feature.

Supporting references: [App privacy details](https://developer.apple.com/app-store/app-privacy-details/), [DSA declaration](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/), [submitting an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/). Release evidence: [build18 verification](../testing/BETA18_RELEASE_2026-11-29.md).
