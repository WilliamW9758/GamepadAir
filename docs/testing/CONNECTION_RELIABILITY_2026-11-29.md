# Connection reliability audit — November 29, 2026

## Observed, not inferred

- User reported Wi-Fi and Bluetooth failed after updating both apps.
- Mac was running `/private/tmp/PocketPadAIGating/.../Gamepad Air.app`, a development copy. Switched to installed app. This is a confounder, not a proven cause.
- Direct TCP to supplied iPhone address timed out; Mac routed through gateway to a different subnet. Neither app pairing nor layout protocol was reached. Network isolation or stale phone IP remains possible; no proof from subnet difference alone.
- macOS Bluetooth daemon confirmed Gamepad Air was actively scanning. Phone eventually appeared, selected connection succeeded, and input stream delivered about 60 frames/sec. Earlier discovery delay remains unexplained.

## Implemented hardening (development only)

- Show current local Mac IPv4 addresses when discovery starts; show diagnostics after 15 seconds without a phone and on connection failure. Explain network isolation, permissions, current IP, hotspot/USB alternatives. Do not infer isolation by comparing address prefixes.
- Stop discovery while connecting. Add Bluetooth reset/unsupported state text.
- Bluetooth connection retrieves the selected known peripheral before falling back to scanning. Avoid requiring a second advertisement after discovery. Apple recommends this reconnection path: https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/BestPracticesForInteractingWithARemotePeripheralDevice/BestPracticesForInteractingWithARemotePeripheralDevice.html
- Report Bluetooth connection stages and actionable handshake timeout. Match service/notification UUIDs explicitly.
- Initial wireless connection stops after two failed attempts, returning control to user. Previously retried forever. Sessions that have connected retain automatic reconnection; USB behavior unchanged.
- Phone reports Bluetooth ready only after advertising completion; errors appear through connectionIssue.
- Subscription timeout tied to attempt UUID, preventing an old timeout from dropping a newer subscription from the same central.
- Terminal session marked stopped before final event so subsequent progress callbacks are suppressed.

## Verification and remaining gate

23 CableTests/WirelessTests passed, including real loopback TLS correct/wrong-code and repeated handshake tests, stream framing/deadlines, backlog, stop/sleep/reconnect, and new bounded initial failure/cancelled-handshake cases. These do not simulate radio or OS pairing UX.

Before release: install development builds, repeat Bluetooth cold connect, disconnect/reconnect, lock/unlock, app relaunch and Mac sleep/wake on Air and Duo. Record time-to-connect and failure stage, not just pass/fail. Exercise denied/re-enabled Bluetooth/Local Network permissions, wrong code then correction, mode switching, and changing Wi-Fi networks. Verify new dialogs and retry button recovery visually. Retest actual Wi-Fi/hotspot and USB fallback.

Release gate: no unexplained stuck Connecting states, no stale held input after loss, successful recovery without restarting both apps. Cross-device and network testing still required; no claim of field reliability or root-cause closure from the single successful Bluetooth test.

Development builds installed on iPhone Air and the stable Mac Applications path (previous Mac app and layout catalog backed up under `~/PocketPad Backups/ConnectionReliability-20261129`). A known-peripheral connection reached service discovery but returned “Bluetooth service unavailable”; initial attempts terminated and dialog appeared, with Connect usable again. Awaiting confirmation of Air/Duo identity and the updated phone’s selected mode before diagnosing this result. Not a successful updated-build pairing test.
