# Bluetooth layout switching — 2026-11-29

## Findings and changes

- Phone previously sent one 16-byte layout payload per Bluetooth heartbeat (~960 payload bytes/s at 60 Hz). It now sends bounded batches based on negotiated notification size, with backpressure and input frames first.
- Background catalog/fetch telemetry previously paused gameplay. Pausing now applies to initial synchronization and changes to output configuration or active mode, with a sticky gate while such a transfer remains incomplete.
- Mac library ingestion refreshed published library state on every controller frame. It now runs only when the snapshot changes.
- Main layout picker immediately reflects the requested layout, shows switching progress, and queues the latest choice ahead of background fetches. Output status is visible on the main screen.

## Verification

- 42 targeted layout and connection tests passed; both iOS and Mac builds succeeded.
- Updated iPhone Air and Mac development apps installed; Bluetooth connection succeeded.
- Switched between Valheim and Valheim live fix comparison in both directions; correct layout and active keyboard/mouse status observed.
- UI automation timing includes its own settling waits and is not a valid latency measurement. Command-to-acknowledgment timing is recorded in the Mac host instead. See measured results below.
- Diagnostic and final command-batching Mac builds succeeded and were installed in the stable Applications path.
- User confirmed Valheim gameplay controls work. Menu navigation still does not work. Both tested Valheim documents use keyboard/mouse output with WASD movement and gameplay actions, rather than native controller navigation. Menu support needs a separate binding/pointer check; this is not evidence of a failed Bluetooth link.

No public release or TestFlight upload was performed. Pairing and local layouts preserved.

## Measured Bluetooth results (iPhone Air, November 29 local time)

Baseline after phone batching / Mac refresh fixes, before Mac command batching:
- Stardew controller → Valheim: 1,149 ms
- Valheim → Valheim live fix comparison: 1,194 ms

Mac command batches increased from 64 to 512 bytes. BluetoothLink continues to fragment at the negotiated MTU and serialize acknowledged writes; wire protocol remains unchanged.

| Switch | Acknowledgment time |
| --- | ---: |
| Valheim comparison → Valheim | 673 ms |
| Valheim → Valheim comparison | 694 ms |
| Valheim comparison → Stardew controller | 582 ms |
| Stardew controller → Valheim | 682 ms |
| Valheim → Valheim comparison | 661 ms |
| Valheim comparison → Stardew controller (restored original selection) | 585 ms |

All six completed without a timeout or disconnect: range 582–694 ms, mean 646 ms. Timing begins when the Mac queues the command and ends when the main thread receives the matching acknowledgment after the returned snapshot has been decoded and its output configuration applied. It excludes time spent opening the dropdown/local selection before queuing and is not a measurement of the phone's display presentation frame. These are existing synchronized layouts; first-time transfers, edits, and arbitrary larger layouts are not covered by the subsecond result.

After the first instrumentation restart, the phone's Bluetooth service was unavailable twice. After the user readied the phone, connection succeeded. A subsequent Mac restart reconnected without that error. This is recorded separately from switch performance, not claimed fixed by batching.

Final targeted rerun: connection/wireless plus document/transfer tests passed (see /tmp/gamepad-switch-final-tests.log). Original Stardew controller selection restored; Bluetooth remains connected with HID output active. User already confirmed Valheim gameplay works; its keyboard/mouse menu-navigation gap remains separate.
