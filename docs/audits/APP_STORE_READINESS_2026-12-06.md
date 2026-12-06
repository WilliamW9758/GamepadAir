# Build 20 release audit — December 6, 2026

## App Store review

Version 1.0 (20) was submitted to Apple and visibly confirmed **Waiting for Review**. Submission ID: `bd76ed85-8596-4ba0-a5f6-42a76f39e578`. Manual release was verified selected before submission. Nothing was released to the public App Store.

The previously approved build 18 was held in Pending Developer Release. Its release was canceled to replace it with the current iPad-capable build 20. The submission includes the app and two existing header/search image assets. Existing iPhone screenshots were preserved; a native 2732 × 2048 iPad screenshot was added. Description and review notes now cover iPad support and hardware-dependent haptics. Review notes link to the public signed/notarized Mac build 20.

Evidence: `docs/release-proof/app-store-build20-submitted.jpg`; iPad asset: `docs/app-store/ipad/01-controller.png`.

## Bug fixed

An expired saved Mac account could prevent anonymous marketplace reads and leave an error notice visible even after a subsequent successful load. Public catalog, creator listings and public downloads now retry anonymously only when authentication requires sign-in. Permission-denied responses are not bypassed; private reads and mutations are unchanged. Successful loading clears the old notice, and canceled/stale requests cannot replace it with an obsolete error.

Two regression tests cover expired credential retrieval, HTTP 401 recovery, download provenance, creator listings, and retaining HTTP 403 failures. This is a **Mac-only source fix**, compiled and tested locally. It is not included in the already-published Mac build 20. Ship it in the next Mac companion update; no iPhone binary replacement was needed for this fix.

## Verification

- Full Swift suite after the fix: **127 GamepadCore + 68 MacSupport tests passed** (195 total).
- Full backend suite with dedicated local PostgreSQL database and current migrations: **189 tests passed**, no database tests skipped. One existing dependency deprecation warning remains.
- PhoneGamepad Release device build succeeded (unsigned local audit build).
- MacGamepad-HID Gamepad build succeeded, including a fresh build after the fix (unsigned local audit build).
- iOS 17 iPhone simulator build launched and rendered onboarding/diagnostics consent.
- iPadOS 17, 12.9-inch iPad simulator: full-screen landscape controller, onboarding, settings, edit mode, selection, one-point resizing, options, undo, and Done tested through the UI. Wi-Fi simulator-to-Mac pairing and layout synchronization succeeded. Controls remained anchored to the lower corners as designed.
- Existing notarized public Mac 20 bundle resource check passed. The original uploaded iPhone 20 archive was no longer in its temporary directory; fresh source builds are not claimed to be revalidation of that exact archive.

Code review covered canonical persistence/validation and history, transport heartbeat/neutralization and reconnect, foreground/background input handling, haptic support/lease, opt-in bounded diagnostics, PKCE/state/nonce and rotating credentials, deletion recovery, and validated public downloads.

Local logs: `/tmp/audit-final-swift.log`, `/tmp/audit-backend-full.log`, `/tmp/audit-phone-build.log`, `/tmp/audit-mac-fixed-build.log`, `/tmp/audit-sim-build.log`.

## Before pressing Release

The owner's requested tester end-to-end pass remains the release gate. This audit does not replace gameplay on physical hardware, a fresh Mac permission/install test, a DNS64/NAT64 test, or deletion of a disposable real Apple/Cognito account. The owner's account was not deleted.

The prior backend regional-policy hardening still requires production MMDB/proxy configuration and deployment verification; local passing tests do not establish that the live geographic gate is active. Track this separately before broadly launching optional AI. See the November 29 audit and `server/deploy/AI_REGION_GATE.md`.

No production backend changes, Mac update-feed changes, or public app release were performed in this audit. Simulator testing added local simulator test layouts to the Mac catalog; existing layouts were preserved.
