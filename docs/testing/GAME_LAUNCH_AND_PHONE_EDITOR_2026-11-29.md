# Game launch connection diagnostics and phone editor — November 29, 2026

- Installed the Mac diagnostic build in the stable Applications path and reconnected over Bluetooth with the user's Slay the spire 2 layout selected.
- User launched a game and reported no disconnect. Local diagnostic log likewise has no Bluetooth disconnect following connection at 21:22:27 America/Chicago. The launched game's identity was not confirmed.
- This build adds bounded local connection phase/error and slow output-call logging. It does not change the 250 ms heartbeat policy. The original intermittent launch-time disconnect is **not confirmed fixed**; diagnostics remain available for reproduction.
- Phone drag release previously cleared its transient preview before SwiftUI delivered the edited document. Keep the preview through that handoff; cancellation still clears it.
- Added directly accessible Width/Height resizing to the phone's selected-control toolbar for rectangles/trackpads, with point values, slider and one-point increment/decrement. Respect canvas and document size limits, preserve independent dimensions and anchor coordinates.
- Mac diagnostic and iPhone editor builds passed. All 20 LayoutDocumentTests passed, including trackpad resize → drag → JSON round-trip preservation.
- Phone physical visual confirmation of drag-release flicker and resizing is pending. No release/TestFlight upload.
