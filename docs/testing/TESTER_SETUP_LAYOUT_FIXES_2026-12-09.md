# Tester setup and layout sync fixes — December 9, 2026

## Changes

- Mac reasserts completed setup when the workspace opens, setup completes, or the phone reconnects. Phone completion now dismisses and records the walkthrough from the root view, independently of whether its presentation has finished mounting. The walkthrough also follows a setup stage when connection state becomes ready.
- Selecting a saved layout in the Mac library now uses the same automatic phone synchronization as the main dropdown. Creating/saving/importing layouts already requested synchronization; selected generated results now do too. Background results do not replace a different selected layout.
- The newest requested selection survives an in-flight command/catalog fetch. A completed older save does not overwrite a newer local edit or unnecessarily select an earlier layout. Identical active content needs no transfer. Existing conflict and unsaved-edit confirmations remain.
- Removed the normal Send to iPhone button; pending selection displays progress. Mac editor output remains paused during editing.
- Removed misleading Accessibility advice from the virtual HID creation error. Keyboard/mouse output checks Gamepad Air Accessibility; gamepad output uses IOHIDUserDevice and the Apple virtual-device entitlement. Steam is not a dependency of that output path.

## Validation

197 Swift tests passed (70 MacSupport, 127 GamepadCore), including two new socket-based regressions for completed setup across reconnect while output is paused and late completion without reconnect. Existing relative-pointer tests confirm joystick aim deltas do not accumulate absolute cursor position.

MacGamepad-HID / Gamepad and PhoneGamepad / Debug builds succeeded. Artifacts: `/tmp/GamepadAir-Dec9-Mac/Build/Products/Gamepad/Gamepad Air.app` and `/tmp/GamepadAir-Dec9-Phone/Build/Products/Debug-iphoneos/Gamepad Air.app`. No TestFlight upload, installed-app replacement, or public release performed.

The friend's exact stuck-screen sequence was not recorded or physically reproduced. Validate with a fresh phone setup against a previously configured Mac, then test selection while catalog fetch/sync is busy, selected AI completion, and explicit conflicts before release.

## Held prompt work and Steam investigation

Per William's instruction, the Valheim/RPG joystick issue was handed to the existing AI prompt-engineering chat for local comparisons. The draft RPG paragraph was removed from the active prompt. No prompt deployment was made. Desired behavior: movement joystick and relative mouse-look joystick for free-camera RPGs, secondary trackpad for menus; preserve cursor-driven controls for other genres. Trackpad pointer frames intentionally move the absolute cursor, unlike relative joystick aim.

Steam may intercept a virtual controller through Steam Input and separately request macOS permissions. For Valheim native controller testing, disable Steam Input in the game's Properties → Controller, relaunch, and test actual gameplay. The specific source of the friend's Steam permission requirement is not yet reproduced; code inspection alone does not establish it. Valve distinguishes controller Input Monitoring from desktop mouse Accessibility in its [controller troubleshooting guide](https://help.steampowered.com/en/faqs/view/33E8-5EDF-24E6-4CFB).
