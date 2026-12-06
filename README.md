# Remora

An Android-first, Wi-Fi-only Flutter remote control app for discovering, pairing with, and controlling compatible Android TV devices and streaming boxes.

## Current Status

- **Phase 1 (Foundation, UI, State, Storage, CI, Tests):** Complete using clearly isolated mock discovery and protocol adapters (`MockDiscoverySource`, `MockRemoteProtocol`) for UI/test development.
- **Phase 0 (Target Protocol Verification — Blocking):** Real device control requires verifying the Airtel Xstream Smart Box's advertised mDNS service, port, pairing mechanism, and supported keys per [PROTOCOL_RESEARCH.md](docs/ADRs/PROTOCOL_RESEARCH.md).

## Architecture

- Feature-first Clean Architecture (`lib/app`, `lib/core`, `lib/features`, `lib/protocols`).
- Riverpod for state management and `GoRouter` for navigation.
- Simple dark Material 3 UI matching [remora_ui.png](design/remora_ui.png) and [DESIGN_SYSTEM.md](docs/ADRs/DESIGN_SYSTEM.md).
- Android Keystore-backed credential storage via `flutter_secure_storage`.

## Verification

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```
