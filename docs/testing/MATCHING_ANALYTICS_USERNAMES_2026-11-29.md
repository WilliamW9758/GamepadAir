# Matching analytics, prompt sharing and public usernames

Implemented November 29, 2026; development Mac installed, AWS API deployed, no public app release.

Matching pages no longer show the feedback checkbox. General → AI feedback has a remembered, off-by-default prompt-sharing toggle. It authorizes the existing seven-day account-linked mismatch feedback only for future declined suggestions, independent of analytics consent. The server capability gate is preserved.

Anonymous diagnostics now support fixed-vocabulary suggestion views/acceptances/skips by position 1–3, final decline, and bucketed time to marketplace suggestions. No prompt, game, layout ID, account ID, request ID or individual timestamp is included. Reports use the existing unauthenticated ephemeral session and daily aggregates. Existing allowed v1 consent becomes undecided for expanded v2 analytics; previous refusals stay off. The updated consent prompt was observed after install and left for the user to choose.

Duplicate local layout names now show a readable numbered suffix rather than a UUID prefix. Public accounts can choose a unique lowercase username (3–24 ASCII letters/numbers/underscores, first character alphanumeric). First authenticated profile load prompts if missing; Not now permits deferral. My submissions exposes the username for later edits. Public listings use it, falling back to Community creator for accounts without one. Stable authentication identity remains issuer + subject; username is never used for authorization.

Migration 0011 adds a nullable uniquely constrained username with DB format validation. Only UPDATE(username) was granted to the API runtime; no broad account-update grant. Runtime rollback-only username write passed after this grant; no real username was assigned. HTTP unauthenticated PUT returned 401. The direct app.routes scan returned false because router representation is deferred; endpoint verification used actual HTTP. API health is OK. Matching aggregate validation passed in the deployed image.

167 backend tests passed, including username auth/validation/uniqueness/persistence and rejection of raw identifying fields in analytics. Eight Swift generation API tests and two UsageMetrics tests passed; Mac Gamepad build passed. No paid generation or real user analytics submission was used for verification.

API image: sha256:131f3c604790bf10122308dff91adbc67cf013a7e32e56a49e5ac0c03ba16c96, layered narrowly over quota API. Worker unchanged. Deployment SSM 977d0243-b3e1-4960-8007-682ba4770a12; final runtime verification 1d89ea27-de31-435b-85c9-14c369a6a200. Previous image configuration saved on host with .pre-analytics-20261129 suffix. Migration is backward compatible with the previous app; do not drop username data on routine rollback.
