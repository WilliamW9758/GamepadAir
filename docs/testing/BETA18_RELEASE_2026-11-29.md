# Build 18 release verification — November 29, 2026

## Live checks

- Public username `gamepadair` saved through the Mac account UI; invalid two-character input disables saving. Name appears on the existing public Stardew Valley card and detail page, persists across restart.
- Marketplace-first Controller request returned the Stardew suggestion in the creation flow (CUA call elapsed 4.9 seconds; approximate observation, not an API latency benchmark). Next shows the separate generation page without a feedback checkbox; Previous restores the cached preview. Accept imported the layout.
- Owner rolling-generation count remained 7 after acceptance. New marketplace job succeeded with feedback false.
- A keyboard/mouse Stardew request with no matching input-family listing generated successfully and imported an editable local layout. Count increased once, from 7 to 8. No optional prompt feedback was retained. No new public listing was created.
- Matching daily aggregates received matchShown1, matchSkipped1, matchAccepted1 and matchingTime. Aggregate payload contract excludes prompt, account, request and layout identifiers.
- Prompt sharing was off and anonymous diagnostics on during the test; user preferences preserved. Generated/imported test copies retained in the local library. Restart preserved the account username and generated layout.
- Previous live generated jobs exercise explicit feedback enabled and disabled; current backend regression tests cover opt-in retention, expiry and anonymous metric allowlists. No new opt-in toggle was made on the user's behalf.

## Automated checks

127 Swift tests passed, including layout runtime/sync, generation client and metrics tests. 167 backend tests passed against a new isolated PostgreSQL database, gamepadair_beta18_test. The initial run without TEST_DATABASE_URL skipped 81 tests; the full database run supersedes it.

Both release archives use build 18. Updated the stale bundled privacy text to match docs/PRIVACY.md. Mac has a separate manifest for account identifiers and AI/submission content; iPhone retains diagnostics-only declarations. Resource checks explicitly validate each platform's declarations.

## Public beta activation

User approved opening generation to signed-in beta testers. Removed the operator-only account allowlist in the existing non-secret runtime settings, preserving standard 5 generations per rolling 72 hours, owner override 50, global daily reservation cap $100, single worker concurrency and existing search guards. Saved previous settings on the host for rollback. API and worker restarted successfully; a non-owner identity passes the allowlist gate. Authentication remains required. This does not create a second real Apple tester account; authenticated owner UI and backend auth/ownership tests cover the flow.

Publication status is recorded after artifact verification. Apple review and broad hardware/gameplay compatibility are separate from these checks.

## Artifact status

iPhone build 18 upload succeeded at 22:33 local time. After sign-in and processing completed, export compliance was saved, Friends and PublicTesters were assigned with automatic tester notification, and PublicTesters explicitly showed **1.0 (18) Testing**. Mac archive notarization/export succeeded; Developer ID, hardened runtime, stapling, resource validation and DMG checks passed. Installed notarized Mac build 18 launched with the existing local layouts and preferences. Public DMG downloaded successfully with SHA256 `2106e65bf7b8ca346c35f156222297be3455364103e64ab161cfd437f0cb4ed0`. Signed Sparkle appcast prepared and published after asset verification. A fresh automatic-update install from 17 was not performed in this pass.


## Distribution follow-through

Website18 published on November 29 (America/Chicago). Root, www and pages.dev each serve two matching Mac18 DMG links, two PublicTesters links and two beta18 notes links. Public copy is provider-neutral. The App Store draft now has current description/reviewer instructions, Utilities category, subtitle, copyright, build18, 4+ calculated rating (UGC declared; not Made for Kids), free pricing and 174 regions excluding mainland China. Manual release remains selected. Owner confirmed personal non-commercial status; DSA non-trader declaration is Active. App Store public review has not been submitted; screenshots and content-rights confirmation remain outstanding.

Source-only changes after the immutable build18 archive: provider-neutral creation notice with privacy link, accurate motion permission text, device-discovery privacy correction, and opt-in local Mac input logging. 127 Swift tests, Mac build, and iPhone simulator build passed. These changes require a subsequent binary and are not claimed as included in build18.
