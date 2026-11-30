# Native iPad support — November 30, 2026

Build19 targeted iPhone only, so iPads used the iPhone compatibility presentation. Enabled universal iPhone/iPad support in all phone target configurations and the project generator. The controller requests a full-screen landscape canvas on iPad. Setup content is centered and capped at 960 points.

Existing canonical geometry is retained: circular controls use point sizes and bottom-corner offsets, while trackpads use proportional canvas dimensions. Added iPad mini (1133 × 744) and 1024 × 768 cases to the shared anchor round-trip test, including explicit stick/button diameter assertions. No saved-layout conversion or pairing reset.

Validation: all 127 Swift tests passed; iOS device Release and simulator Debug builds succeeded with development build number20. Built Info.plist confirms UIDeviceFamily [1,2], full-screen requirement and both landscape iPad orientations. Logs: /tmp/gamepadair-ipad-tests.log, /tmp/gamepadair-ipad-build.log, /tmp/gamepadair-ipad-simulator.log.

Physical iPad mini connected, but Developer Mode is disabled. Installation, visual sizing, editor gestures, and connection/gameplay verification on the actual device remain pending. No TestFlight upload or public release performed.

Physical-device follow-up: after the owner enabled Developer Mode, the first install was rejected because the existing provisioning profile excluded the new iPad. Rebuilt for its specific destination with automatic provisioning/device registration; build succeeded. Installation then succeeded in place and devicectl confirmed application launch. Owner visual/layout testing remains pending.

Owner reported the native iPad build mostly works; absent haptics were identified as a hardware limitation and the owner requested leaving haptic settings unchanged. Archived universal iOS build20 at /tmp/GamepadAirRelease20/iphone.xcarchive; resource checks and a fresh 127-test Swift run passed. App Store Connect upload succeeded on November30; processing and tester activation tracked separately. Mac20 already published and compatible; no protocol change.

TestFlight activation completed: Apple finished processing build20. Saved the Apple-OS-only encryption response and iPad test notes; assigned Friends and PublicTesters with automatic notification selected, then submitted for beta review. App Store Connect subsequently confirmed Build20 **Testing**, both groups assigned, expires in90days. Local proof: docs/release-proof/testflight-build20-testing.jpg. Public App Store build18 submission unchanged.
