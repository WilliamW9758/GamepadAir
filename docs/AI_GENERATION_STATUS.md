# AI generation implementation status

November 26, 2026 — development implementation, not a public release.

The Mac one-shot creation flow is wired to an authenticated, idempotent job API. It persists
request identity, shows generation progress, resumes polling, marks completed entries unread,
validates downloaded documents and preserves intervening local edits. Generated layouts remain
private and are not automatically activated or published. The UI stays disabled unless the server
advertises generation availability. The iPhone remains signed out.

Backend implementation and detailed audit: [server/GENERATION.md](../server/GENERATION.md).
Privacy text for review before activation: [AI_PRIVACY_DRAFT.md](AI_PRIVACY_DRAFT.md).

Verified:
- 109 PostgreSQL/backend tests, including ten generation tests (ownership, replay, concurrent
  replay, quota, failure/expiry, provider adapter, and deletion).
- Existing 171 Swift tests and two added generation API tests.
- HID-enabled Mac build and locked production Docker image build.
- Live RDS backup retention, encryption, deletion protection and private accessibility settings.

Not yet verified/deployed:
- Real Anthropic request, token usage/cost and output quality on representative games.
- API migration/grants and dedicated production generation worker/secret permissions/alarms.
- End-to-end signed-in Mac UI against a live provider, restart recovery and actual play testing.
- Database restore drill and public privacy/App Store disclosure update.

Generation is deliberately disabled by default. No public release or production migration was
performed during this implementation. Existing server/ files were already untracked in this
shared checkout; they were preserved, not swept into a repository-wide commit.
