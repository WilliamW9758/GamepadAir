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

## Native verification boundary

The backend/testing chat owns native verification against this exact Mac build. The user completed real Apple sign-in in the installed previous build before handoff, preparing a persisted-session upgrade check. At this record's creation, verification of the updated build's restored session, info popover, cancellation and offline recovery is still pending.

The tests above use injected credentials, stores and transports; they do not establish every real Apple/browser or physical-phone outcome. Setup routing is exercised through shared state logic; a complete connected-phone setup walkthrough is outstanding. Profile/username failure notices and prompt retention were reviewed in the view code, not exercised through a live failing account endpoint. No paid generation, publication, release, or local layout migration was performed for this fix.
