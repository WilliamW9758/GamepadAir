# AI region production verification — December 6, 2026

## Status

API and generation worker deployed together. Infrastructure and region-admission checks passed. **The signed-in Mac → public HTTPS API → provider generation → Mac editor test passed.** No App Store release was performed.

## Deployment

- Both services use ECR digest `sha256:611ef6d7dce4516ee7bc4067874bfff0cd7234868368e7bdf8e77275a83d0b22` (tag `regions-20261206-01`).
- Existing tester quotas, enabled state, and account overrides preserved and compared after deployment. No active/queued jobs at preflight. No schema migration.
- Country source: unmodified December 2026 DB-IP Country Lite, CC BY 4.0. Publisher SHA1 `4b021e5c70e810a04ef3eee0eafe85b4b232dd9c`; metadata build epoch `1796092673`.
- Country directory mounted read-only. Only the exact Docker/Caddy peer `172.17.0.1` is trusted for forwarded addresses. API listens on host loopback; EC2 security group exposes only TCP 80/443. No public diagnostic endpoint or authentication bypass was installed.
- API and worker are active; public readiness endpoint returns 200. Privacy wording and data attribution published in commit `8e351fa`.
- Initial updater run rejected the default Python user agent; an explicit identifiable updater user agent succeeds. Initial root umask hid the data directory from the API UID; explicit 0755 fixed this. Both issues were corrected and repeated checks passed before declaring readiness.

## Evidence

- PostgreSQL-backed backend tests: **191 passed**.
- Inside the deployed API image with the real production MMDB: US IPv4 and CA IPv6 accepted; CN/RU rejected with 403 `ai_region_unavailable`; private peers, missing DB and simulated stale DB rejected with 503 `ai_region_unverified`.
- Deployed API admission function against the production DB, using a rollback-only transaction: unsupported/private requests created no jobs or budget rows. This is an operator integration test, **not** a Cognito-authenticated HTTP test.
- Worker admission rejects absent, obsolete and unsupported-country evidence before provider work. Exact-peer Uvicorn forwarding tests reject spoofed chains.
- Isolated loopback-only HTTP test on the production host used the production Caddy image and same `reverse_proxy` behavior plus the deployed API image. Forged X-Forwarded-For, CF-IPCountry and X-Real-IP could not turn a private actual peer into a supported country. Test containers/files removed. This does not simulate real connections originating in every country.
- Daily `pocketpad-country.timer` refresh successfully rerun. Hourly `pocketpad-country-health.timer` publishes database age to CloudWatch. `GamepadAir-AI-CountryDatabaseFreshness` is **OK**, warns after 35 days or missing two-hour observations; enforcement fails closed after 45 days. Alarm currently has **no email/SNS action**; it is visible in CloudWatch.
- Successful deployment SSM command: `0ff26d71-8e7b-4076-8d9b-54e1d8eed8b7`; final admission check: `fd7189b0-2036-4a1c-ba6a-dafc5cd1033c`; proxy check: `6adf890e-9d99-452c-9a8b-ab34885b3a13`.

## Recovery / boundaries

Root-only prior config/scripts/services are saved at `/etc/pocketpad/region-backup-20261206`. If rollback is needed, disable AI before restoring an older service that lacks region checks; do not silently remove enforcement while AI remains enabled. Preserve account limits and database contents.

Country-only lookup is not VPN-resistant identity/location verification. Ukraine remains conservatively excluded because subdivision restrictions cannot be resolved by country-only data. Review provider regions when changing provider or policy. Neither this check nor the Mac release completes a fresh physical gameplay test.

## Final signed-in generation test

Completed December 6, 2026 after the user signed in to Gamepad Air. Submitted “Region verification — Chess” through the Mac New layout → Start with AI help → Agree & Create UI. The test requested a simple pointer, left/right click and Escape layout; no private user content was submitted.

- Production request `4711d358-9da9-49eb-baca-ce6c2ec022c3`, created `2026-12-06T07:27:14.624230Z`, completed with status `succeeded`, source `generated`, no error, and a stored result.
- Actual request admission recorded `US` with policy `anthropic-2026-11-12-v1`. The production worker completed a real provider call (`claude-sonnet-5-5`), not just a marketplace import.
- Prompt and starter fields were cleared on completion. No token extraction, auth bypass, account-limit change, or public marketplace submission was used for this test.
- Mac displayed “New layout ready” and rendered the returned Pointer / Right / Esc / Click controls in its editor. Save was disabled because the result was already saved. The test layout remains available for inspection.
- The editor also displayed “2 controls overlap” at the connected 1,366 × 1,024 pt preview. Generation/integration succeeded, but this result is **not** a layout-quality or physical gameplay pass; overlap quality remains a separate improvement.

All region rollout verification items are now complete within the evidence boundaries above. Actual foreign-country network egress was not used; rejected countries were tested on the production host with controlled request addresses and real country data.
