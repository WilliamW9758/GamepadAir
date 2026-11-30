# Mac AI entry and account recovery verification

## Changes

Setup and New layout allow selecting AI while signed out or while service availability is being checked. Setup opens the same creation/sign-in flow. Generation remains gated on a valid session, available service, name, description, and explicit Agree & Create. Failed checks preserve the typed description and offer retry. The information icon has both a tooltip and a clickable explanation.

All five client endpoint fallbacks now use `https://api.gamepadair.com`. Explicit saved development/staging overrides remain intact; Server connection offers Use default. Capability checks bypass URLCache.

Restoration validates or refreshes saved credentials before considering the session usable. Missing or failed refresh credentials offer sign-in recovery. Sign-out clears local credentials and revokes the refresh token without opening hosted logout. It does not sign out the user's browser/Apple session globally. An unsuccessful local credential deletion is reported rather than represented as successful sign-out.

## Automated evidence

`swift test`: **191 tests passed** (64 MacSupport, 127 GamepadCore). Relevant coverage is in `MarketplaceAuthTests` and `LayoutGenerationTests`.

| Case | Evidence / expected behavior |
| --- | --- |
| Fresh install or upgrade without an endpoint preference | Injected UserDefaults tests resolve production |
| Explicit localhost/staging preference | Preserved; blank preference falls back to production |
| Signed-out setup and New layout AI entry | Shared gate matrix allows entry and selects sign-in action |
| Loading, disabled or unavailable service | Entry stays available; generation disabled; manual creation available |
| Offline capability check then recovery | Injected transport fails then succeeds; cache policy asserted |
| Valid restored session | Injected credentials restored without refresh |
| Expired session with refresh token | Injected refresh succeeds before identity is exposed |
| Missing refresh token / failed refresh | Requires-sign-in error and credential cleanup tested |
| Sign-in canceled or failed, then retried | Injected browser/exchange failures leave no credentials; retry succeeds |
| Sign-out with offline revocation | Local credentials cleared first; failure reported; repeat sign-out harmless |
| Keychain cleanup failure | Failure preserves identity and does not revoke as if cleanup succeeded |
| Generation service/region rejection | Structured server message reaches the client |
| Invalid name/prompt, busy or checking session | Shared gate prevents creation |

## Build evidence

Both builds succeeded:

- Mac: `/tmp/PocketPadPlaytestFix/Build/Products/Gamepad/Gamepad Air.app`
- iPhone: `/tmp/PocketPadPlaytestFixPhone/Build/Products/Debug-iphoneos/Gamepad Air.app`

Mac `codesign --verify --deep --strict` passed. Logs: `/tmp/PocketPadPlaytestFix-tests.log`, `/tmp/PocketPadPlaytestFix-mac.log`, `/tmp/PocketPadPlaytestFix-phone.log`.

## Native verification

The backend/testing chat verified the exact signed Mac build above. Local evidence: `server/.local/playtester-ai-20261130/native-verification.json` (not committed).

| Native case | Observed result |
| --- | --- |
| Real Apple sign-in in the previously installed app, followed by starting the corrected build | Session persisted; AI opened the description without redundant sign-in; a filled form enabled Agree & Create (not submitted) |
| Information button and Check again | Explanation popover opened; rechecking preserved typed name and description |
| Sign-out | Displayed Signed out on this Mac without opening hosted browser logout |
| Temporarily unreachable API (`http://127.0.0.1:9`) | Visible connection error and retry; AI remained selectable and offered sign-in |
| Cancel sign-in prompt while API unavailable | AI form retained; switching AI off enabled manual creation |
| Real sign-in while API unavailable, then Use default | Connection error remained visible; restoring production loaded the account and restored normal AI entry |

All 34 pre-existing local layout records were unchanged. The account was left signed in, the production endpoint restored, and blank forms canceled. The signed test build remains running; the installed app was not replaced. No paid generation or publication occurred.

## Remaining verification limits

Automated credential/store/transport tests do not establish every real Apple/browser outcome. Native cancellation above covered the app's sign-in confirmation prompt; browser cancellation and expired-token failures remain simulated coverage. Setup routing is exercised through shared state logic; a complete connected-phone setup walkthrough is outstanding. The info popover was clicked successfully; hover behavior was not separately recorded. Offline account loading was exercised natively, but a specific username-validation failure was not. Public updater packaging was not released or tested through an actual update distribution. No release or local layout migration was performed for this fix.
