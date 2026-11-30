# Gamepad Air technical guide

[Back to Gamepad Air](../README.md)

## Playing the beta

Gamepad Air requires **macOS 15+** and **iOS 17+**, with the Mac companion and iPhone app installed. Use the current matching builds linked in the [README](../README.md). The distributed apps do not require Xcode or Developer Mode.

- **USB:** use a data-capable cable and keep the iPhone app open.
- **Wi-Fi:** both devices need a network that permits communication between clients. Guest, hotel, and apartment networks may isolate devices even on the same Wi-Fi.
- **Bluetooth:** select Bluetooth in both apps and follow pairing setup.
- **Keyboard & mouse:** allow Accessibility access on the Mac when prompted.
- **Virtual controllers:** Xbox and PlayStation emulation depend on game support. Steam Input settings and menu navigation behavior vary by game.
- **Haptics:** button feedback is configurable per layout; game rumble depends on game support.

Local play, layout editing, and marketplace browsing/downloads do not require an account. Sign in with Apple on Mac to submit layouts or use AI-assisted creation. Submissions are reviewed before publication. AI searches the marketplace first; generation currently allows five requests per rolling three days, subject to shared capacity. Review generated mappings before playing.

### Mac updates

Build 14 and later support signed automatic updates through Sparkle. Use **Gamepad Air → Check for Updates** to check manually. Update checks run at launch and every six hours, with a quiet notice when a release is available. Preferences are in **General → Updates**. Build 13 and earlier require one manual download and install.

For issues, include both app build numbers, device/OS versions, transport, and reproduction steps in a [bug report](https://github.com/WilliamW9758/GamepadAir/issues). Do not include pairing codes, credentials, or private prompts.

## Development

The apps use Swift, SwiftUI, and UIKit. Shared Swift packages implement core controller and layout behavior. The Mac app uses [Sparkle](https://sparkle-project.org) for signed updates; the core and iPhone app have no third-party package dependencies.

```sh
swift test
swift run gamepad-host --monitor
```

Building virtual controller output requires Apple's restricted virtual-HID entitlement and appropriate signing. A normal development signing setup alone is not sufficient.

- [Build and device setup](SETUP.md)
- [Signing and virtual-HID authorization](AUTHORIZATION.md)
- [Architecture](ARCHITECTURE.md)
- [Canonical layout format](layout-format/README.md)
- [Validation](VALIDATION.md)
- [Release plan](RELEASE_PLAN.md)
- [Privacy](PRIVACY.md)

### README artwork

The images in `docs/images/` are the approved App Store campaign artwork, reused unchanged. They illustrate the product; the game scenery is not an included game. Actual app screenshots are available in [docs/screenshots](screenshots/).
