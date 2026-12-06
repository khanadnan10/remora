# Architecture

## 1. Principles

- Feature-first Clean Architecture, kept pragmatic.
- UI must not know protocol details.
- Domain commands must be semantic (`pressKey( RemoteKey.ok )`), not protocol-specific.
- Discovery and control are separate concerns.
- Protocol adapters declare capabilities and own pairing/transport details.
- No backend in MVP; all communication is phone-to-device over the local network.

## 2. Suggested project structure

```text
lib/
  app/
    app.dart
    router.dart
    theme/
      app_theme.dart
      app_colors.dart
  core/
    errors/
    logging/
    network/
    permissions/
    result/
  features/
    discovery/
      data/
        discovery_repository_impl.dart
        sources/
      domain/
        entities/
        repositories/
        use_cases/
      presentation/
        providers/
        screens/find_tvs_screen.dart
        widgets/
    devices/
      data/
      domain/
      presentation/
    pairing/
      data/
      domain/
      presentation/
    remote/
      data/
      domain/
      presentation/
        screens/remote_screen.dart
        widgets/
  protocols/
    remote_protocol.dart
    protocol_registry.dart
    adapters/
      # Add only after protocol is verified.
  main.dart
test/
  unit/
  widget/
  integration/
```

## 3. Domain model

```dart
enum DeviceConnectionState {
  discovered,
  notPaired,
  pairing,
  paired,
  connecting,
  connected,
  disconnected,
  unsupported,
  error,
}

enum RemoteKey {
  up, down, left, right, ok,
  back, home, menu,
  volumeUp, volumeDown, mute,
  channelUp, channelDown,
  power, input,
  live, record, guide,
  playPause, assistant,
  digit0, digit1, digit2, digit3, digit4,
  digit5, digit6, digit7, digit8, digit9,
  red, green, yellow, blue,
}

class DeviceCapabilities {
  final Set<RemoteKey> supportedKeys;
  final bool supportsAppLaunch;
  final bool supportsTextInput;
  final bool supportsVoice;
}
```

Keep entities immutable. Use a stable internal device ID; do not use IP as the permanent ID because DHCP can change it. A MAC address can be an optional local identifier where available, but should not be assumed stable/visible on all networks.

## 4. Protocol abstraction

Define a contract similar to:

```dart
abstract interface class RemoteProtocol {
  String get id;
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint);
  Future<PairingResult> pair(DeviceDescriptor device, PairingInput input);
  Future<RemoteSession> connect(DeviceDescriptor device);
}

abstract interface class RemoteSession {
  DeviceCapabilities get capabilities;
  Future<void> sendKey(RemoteKey key);
  Future<void> launchApp(String appId);
  Future<void> disconnect();
}
```

The actual contract may be adjusted after the protocol spike. Do not implement fake methods that always return success.

`ProtocolRegistry` selects adapters based on verified service discovery, device metadata, and protocol evidence. Do not select an adapter solely from a device display name.

## 5. State management

Use Riverpod (or another single chosen state-management solution; do not mix patterns).

Suggested providers/controllers:
- `discoveryControllerProvider`
- `discoveredDevicesProvider`
- `savedDevicesProvider`
- `pairingControllerProvider(deviceId)`
- `remoteSessionProvider(deviceId)`
- `deviceCapabilitiesProvider(deviceId)`

Represent loading, success, empty, and failure states explicitly. Avoid boolean soup such as `isLoading`, `hasError`, `isConnected`, `isPairing` all being independently mutable.

## 6. Data flow

### Discovery
UI → DiscoveryController → DiscoveryRepository → mDNS/NSD discovery source → discovered endpoints → protocol identification → device list.

### Pairing
Device card → PairingController → selected protocol adapter → pairing transport → pairing result → secure credential store → saved device.

### Remote command
Button tap → `RemoteCommand` → RemoteController → active `RemoteSession` → protocol adapter → network transport → target device.

## 7. Storage

Persist:
- User-friendly device name.
- Stable local device identifier if available.
- Last known host/IP as a hint, not a guaranteed address.
- Protocol adapter ID and non-secret metadata.
- Secure credential reference.

Store pairing secrets/tokens in Android Keystore-backed secure storage. Store only a reference or encrypted metadata in ordinary app storage. Provide Forget Device to remove both metadata and secret.

## 8. Network behaviour

- Discover only on the connected local network.
- Use protocol-defined service discovery where possible (mDNS/DNS-SD/NSD).
- Do not brute-force broad port ranges.
- Set finite timeouts and bounded retries.
- Handle IP changes and network changes.
- Avoid blocking the UI isolate.
- Close sockets and discovery subscriptions on dispose/background where appropriate.
- Do not assume multicast discovery works on every router; retain manual IP as fallback.

## 9. Error model

Use typed errors such as:
- `NetworkPermissionDenied`
- `NoActiveNetwork`
- `DiscoveryTimeout`
- `DeviceNotFound`
- `UnsupportedProtocol`
- `PairingRequired`
- `PairingRejected`
- `PairingTimeout`
- `AuthenticationFailed`
- `CommandUnsupported`
- `TransportDisconnected`
- `CommandTimeout`

Translate technical failures into short user-facing messages; keep diagnostic details available without secrets.

## 10. Logging

Use structured logs with redaction. Never log pairing PINs, private keys, tokens, certificates, or full credential payloads. Avoid sending logs off-device in MVP.
