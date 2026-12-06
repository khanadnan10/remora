# WiFi Remote

A Wi-Fi-only Android remote app for discovering, pairing with, and controlling compatible Android TV devices and set-top boxes. The first target is the user's Airtel Xstream Smart Box.

> **Important product constraint:** Wi-Fi connectivity alone does not make a device controllable. A target must expose a supported network control protocol/API and permit pairing. The app must never imply universal compatibility until a device/protocol combination has been verified.

## Product goals

1. Discover compatible TVs/streaming boxes on the same local network.
2. Pair securely using the pairing flow supported by the target device.
3. Provide a simple remote UI inspired by the supplied Airtel Xstream physical remote.
4. Keep device-specific communication behind protocol adapters so support can expand without rewriting the UI.
5. Fail clearly when a device is discoverable but not controllable.

## MVP

- Android-first Flutter application.
- Two primary screens: **Find TVs** and **Remote**.
- Local network discovery, manual IP entry, device details, pairing, connection state.
- Remote controls: D-pad/OK, Back, Home, Menu, Assistant/voice action if supported, volume, channel, mute, power, Live, Record, Guide, numeric keypad, and app shortcuts.
- Controls are capability-aware: unsupported actions are disabled or hidden and explained.
- No IR, Bluetooth, cloud relay, account, telemetry, or backend in MVP.

## Documentation

- [PRD](PRD.md)
- [Architecture](ARCHITECTURE.md)
- [Design system](DESIGN_SYSTEM.md)
- [Protocol research](PROTOCOL_RESEARCH.md)
- [Roadmap and tasks](ROADMAP.md)
- [Test plan](TEST_PLAN.md)
- [Security and privacy](SECURITY_PRIVACY.md)
- [Architecture decisions](ADRs/0001-product-and-architecture.md)
- [AI coding instructions](AGENTS.md)

## Development principles

- Verify the target protocol before building a large control implementation.
- Do not hardcode the sample IP address or MAC address from screenshots.
- Do not claim a button works until the protocol adapter and target device have been tested.
- Keep UI, domain logic, discovery, pairing, and protocol implementations separate.
- Prefer small, reviewable changes with tests.
