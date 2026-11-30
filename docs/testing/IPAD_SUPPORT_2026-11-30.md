# Native iPad support — November 30, 2026

Build19 targeted iPhone only, so iPads used the iPhone compatibility presentation. Enabled universal iPhone/iPad support in all phone target configurations and the project generator. The controller requests a full-screen landscape canvas on iPad. Setup content is centered and capped at 960 points.

Existing canonical geometry is retained: circular controls use point sizes and bottom-corner offsets, while trackpads use proportional canvas dimensions. Added iPad mini (1133 × 744) and 1024 × 768 cases to the shared anchor round-trip test, including explicit stick/button diameter assertions. No saved-layout conversion or pairing reset.

Validation: all 127 Swift tests passed; iOS device Release and simulator Debug builds succeeded with development build number20. Built Info.plist confirms UIDeviceFamily [1,2], full-screen requirement and both landscape iPad orientations. Logs: /tmp/gamepadair-ipad-tests.log, /tmp/gamepadair-ipad-build.log, /tmp/gamepadair-ipad-simulator.log.

Physical iPad mini connected, but Developer Mode is disabled. Installation, visual sizing, editor gestures, and connection/gameplay verification on the actual device remain pending. No TestFlight upload or public release performed.
