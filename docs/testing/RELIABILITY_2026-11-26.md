# Connection reliability sprint — November 26, 2026

Development changes after public build 17; not a release certification.

## Fixes

- Mac sleep suspends the current session, interrupts its stream, and releases input. Wake retries the same transport with a fresh handshake while retaining the virtual controller. Explicit Disconnect cancels the session and cannot be undone by a later wake notification.
- Pending command bytes are discarded on suspension; incomplete layout commands cannot spill into a new stream.
- iPhone ignores incoming connections queued by a listener that has already been stopped or replaced (backgrounding or transport changes).

## Automated checks

- Full Swift package suite: 171 tests passed (46 MacSupport + 125 GamepadCore).
- Added coverage for disconnect/reconnect with sequence reset, sleep releasing held input, no retries during sleep, wake reconnect, and stop remaining stopped after wake.
- Encrypted Wi-Fi test now performs three fresh handshakes and verifies canceled links cannot deliver data. Wrong pairing codes remain rejected.
- Debug Mac and physical-device iPhone builds succeeded.

These use local stream pairs and real Network.framework TLS over loopback. They do not substitute for physical cable, radio, or OS sleep tests.

## Installed test builds

Fixed builds installed on the iPhone Air (iPhone18,4) and Mac. Mac uses the HID-enabled Gamepad configuration; its signature and virtual-controller entitlement were verified. Both use local build number 17 and are development builds, not a new public release. USB connection after installation passed and the phone layout appeared on Mac.

## Physical checks

| Scenario | Result |
| --- | --- |
| iPhone Air USB initial connection | Passed: Mac UI showed Connected and received phone layout |
| USB unplug/replug | Passed: operator confirmed automatic reconnect |
| iPhone lock/unlock over USB | Passed: operator confirmed automatic reconnect |
| Mac actual sleep/wake over USB after fix | Passed: operator confirmed automatic reconnect and working controls |
| Wi-Fi initial connection | Passed: Bonjour discovery, authenticated connection and phone layout received with USB unplugged |
| Wi-Fi reconnection | Passed after phone lock and Mac sleep; network-loss recovery still pending |
| iPhone lock/unlock over Wi-Fi | Passed: operator confirmed automatic reconnect and responsive controls |
| Mac actual sleep/wake over Wi-Fi after fix | Passed: operator confirmed automatic reconnect and responsive controls |

No layout, pairing credential, marketplace, or production release changes are part of this sprint.
