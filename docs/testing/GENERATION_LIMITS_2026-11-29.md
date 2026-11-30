# Generation allowance and retry guidance — November 29, 2026

Deployed API quota-api-20261129-01 and worker quota-worker-20261129-01 as narrow layers over their respective previously deployed images. No schema migration or generator prompt changes.

- Standard allowance: five requested generations per rolling 72 hours. Per-job budget events expire at the exact release time; advisory lock serializes reservation and idempotency.
- Marketplace search/acceptance does not consume generation events or $5 generation reservations. Separate matching abuse guards: 30 searches/account/hour, 100 globally/hour, plus existing one-active-job and queue guards.
- Generation allowance is reserved when declining suggestions or immediately before calling the provider when there are no matches. Failed/ambiguous paid attempts remain counted; there is no automatic paid retry.
- Daily global safeguard remains conservative reservations, not actual billing. Testing deployment raises it to $100/day with $5 reservations. William's account override is 50 generations/72 hours; five recent actual generations were backfilled, leaving 45 at verification. Old monthly counters are ignored. Marketplace results excluded from backfill.
- Structured 429 errors distinguish active request, queue, matching rate, rolling allowance, and daily capacity. Timestamped limits provide retry_at and Retry-After. Mac shows local date/time; active-request message directs user to finish their existing choice. The worker persists quota errors with explicit retry timestamps when no candidate was found.
- A rejected decision with 429 restores authoritative marketplace choices so users can use an existing layout instead.

Validation: 165 backend tests passed with local PostgreSQL; eight Mac generation API tests passed; Mac Gamepad build passed. Live services running expected digests, readiness healthy. Rollback-only live reservation succeeded for testing account; no paid provider call made. One existing marketplace request preserved. Installed Mac locally and observed the specific active-request guidance replacing the generic error. No TestFlight release.

Deployment SSM: 990277c7-f0c8-4f6e-bf30-57f86ec6e71c. Verification/backfill: a57a84c4-6de6-456d-a798-c0bed2d8655c. Config/launcher/image backups on host have suffix .pre-quota-20261129. Do not restore old quota code without reconciling its monthly accounting policy.
