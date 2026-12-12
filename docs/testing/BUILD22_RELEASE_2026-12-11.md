# Build 22 release — December 11, 2026

## App Store

Version 1.0 build 22 submitted with manual release selected. Apple status: Waiting for Review. Submission `cf645396-f6eb-4ff4-9f1b-e254a2362f19`, shown December 11 at 11:44 PM CST. Includes the prior header and search artwork. Previous build20 submission withdrawn to replace its binary. Review notes now link to the matching signed/notarized Mac22 download. No public App Store release performed.

## TestFlight

Build22 `8a33d192-6c33-4176-8381-4e1a0f5069f0` uploaded, processed, encryption declaration completed (Apple-system encryption only), and verified Testing for Friends and PublicTesters. Automatically notify testers enabled. Public link remains https://testflight.apple.com/join/ZaVJEpX3.

## Mac and website

Mac22 archived, Developer ID signed, notarized, stapled, codesign/Gatekeeper checked, packaged and published at https://github.com/WilliamW9758/GamepadAir/releases/tag/v1.0-beta.22. Independently downloaded DMG matches SHA256 `550f5ddffffef4346939be9dd853f1c9912d5547cc08daceb2641c7fa5ed7776`. Signed Sparkle feed generated with the existing production key, key match checked, and public build22 feed verified.

Cloudflare production deployment succeeded with 10 files. Root, www and pages.dev HTTPS responses each contain two build22 DMG links, two PublicTesters links, no Friends link. English/Chinese release copy and matching iPhone/iPad22 instructions updated; interactive demo preserved. Website ZIP matches deployed source. No DNS/backend changes.

## Validation and scope

197 Swift tests passed (70 MacSupport and 127 GamepadCore). Both distribution archives and exports succeeded; release resource checks passed. Includes setup-completion recovery, automatic library-selection synchronization, queued selection/edit preservation, and clearer virtual-controller errors. See TESTER_SETUP_LAYOUT_FIXES_2026-12-09.md for details and physical-test limitations. No new physical gameplay or automatic-update installation test was performed for this release.

Experimental RPG AI prompt changes remain held; no prompt deployment. Unrelated backend, prompt lab and documentation work preserved.

Artifacts: `/Users/williamwu/PocketPad Backups/Beta 1.0-build22-2026-12-11/`.
