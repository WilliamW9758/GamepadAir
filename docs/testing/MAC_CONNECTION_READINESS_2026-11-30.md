# Returning-user connection readiness

The regular Mac Connect action previously used `canStart`, which combines transport readiness with game-output requirements. Setup instead connected in monitor mode. This allowed missing Accessibility permission, a missing target application, or an unsupported saved controller mode to disable regular USB connection even though setup could connect. The tester's exact blocking state was not captured.

Regular Connect now uses shared transport-only readiness. USB requires no wireless selection or pairing code; Wi-Fi and Bluetooth retain their destination and code checks. Setup's later input/practice requirements remain intact. Stopped sessions clear the pairing-attempt flag, and a stale flag cannot disable a new attempt when no session is running.

The existing session starts with monitor output, resolves input type from the validated phone layout, and falls back to monitor output on output initialization errors. The connection page now exposes recovery controls both before and after connection. Input failures keep the connection page visible and do not claim readiness to play. Use active app updates the running session; Retry input rebuilds keyboard/mouse output without reconnecting. Unsupported controller builds direct users to select a compatible layout.

Verification: all 193 Swift tests passed (66 MacSupport, 127 GamepadCore). Tests include USB with empty/stale wireless settings and wireless code/destination validation. Existing session tests cover reconnect, sleep/wake, explicit stop, and setup transitions. The final MacGamepad-HID/Gamepad build passed, and codesign --verify --deep --strict succeeded for /tmp/PocketPadConnectionFix/Build/Products/Gamepad/Gamepad Air.app. No physical cable test or updater release is claimed; no running app was restarted, and no local layouts or saved preferences were changed.


## Physical USB verification

Tested the signed fix build on November 30 with the connected physical iPhone Air, using iPhone Mirroring to operate its existing app. Both devices started on the regular connection flow, without opening setup.

- Mac USB Connect was enabled. One click connected, dismissed the phone connection card, and showed active HID output.
- An independent macOS GameController observer detected the virtual controller. A phone Action press produced button A=1 followed by A=0. Dragging the left stick produced x=0.5108912, y=0.06769707, followed by neutral values on release.
- Explicit Disconnect returned both apps to connection screens. Connect remained enabled and successfully reconnected.
- The user physically unplugged the cable. The Mac entered reconnecting state and the phone returned to its USB connection screen.
- The user replugged the cable without pressing Connect or opening setup. Both apps recovered automatically; the same button/stick events and neutral releases were observed again through GameController.
- All 34 local Mac layout records remained exactly unchanged. The fix build was left running and connected to the phone's existing Stardew Valley controller layout. No app release or phone installation was performed.

This verifies controller input delivery to macOS, not a particular game's response. Missing-permission/unsupported-controller recovery was not physically induced during this run. Local evidence is in server/.local/cable-e2e-20261130/ (not committed).
