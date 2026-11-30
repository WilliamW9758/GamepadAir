# Marketplace-first AI creation UI — November 29, 2026

The Mac creation dialog now holds a search screen for up to five seconds. Candidates render automatically in that dialog; longer searches continue in the background and reopen it when the current new request has candidates. Early polling is once per second for five polls, then every three seconds. Pending choices remain accessible in the library.

Accepting a candidate uses the existing pinned-revision decision API, skips layout generation, and imports the marketplace document with provenance. Declining closes the dialog and resumes the same durable generation request. Import status says “Adding marketplace layout”; the decline action is pinned below the scrollable previews.

Live validation: a controller request for Stardew Valley returned the rendered published layout within the initial five-second dialog. Accepted it and observed “Marketplace layout added to your library.” A new Stardew Valley copy remains in the local library; original Slay the spire 2 selection restored. This was one live sample, not an SLA. Other game identification/model requests and queue waits may take longer.

Backend feedback extension in server/pocketpad/generation.py:
- Existing decline decision remains recorded for continuation.
- Exact prompt + interpreted intent + offered candidate IDs/revisions/digests/titles are retained only with separate explicit share_feedback consent (off by default).
- Feedback stored in existing generation decision JSONB; no schema migration. Retries compare decision fields excluding server-added feedback. Account deletion cascades; job expiry scrubs feedback after seven days.
- Existing anonymous diagnostics consent does NOT authorize prompt logging. Updated privacy text explains the separate feedback.
- Capability marketplace_feedback gates the checkbox. Server extension is implemented/tested locally, NOT deployed to AWS; checkbox stays hidden on older servers.

Validation: Mac app build passed and installed. 7 Mac generation API tests passed. 57 backend generation/search integration tests passed on a fresh dedicated PostgreSQL database, gamepadair_match_choice_test, migrated to head. Tests cover accept bypass, decline continuation, idempotent retry, stale offers, separate feedback consent and expiry. Initial run against an older test database failed because it was at migration 0009; no production schema/data was touched.
