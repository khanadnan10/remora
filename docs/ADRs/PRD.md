# Product Requirements Document — WiFi Remote

**Status:** Draft for implementation  
**Product name:** WiFi Remote  
**Platform:** Android first; iOS is a later consideration  
**Framework:** Flutter / Dart  
**Primary target:** Airtel Xstream Smart Box (device shown in the user's discovery screenshot as `XStream_Smart_Box_001`)  
**Product type:** Local-network remote control

## 1. Problem

People often misplace, damage, or dislike using the physical remote supplied with a TV or streaming box. Existing mobile remotes may be cluttered, confusing, or tied to a single vendor. This project aims to provide a clean, phone-based remote for compatible devices on the same Wi-Fi network.

The project must solve the real connectivity problem, not merely reproduce a remote-shaped UI. Device discovery, pairing, protocol support, and command compatibility are first-class product requirements.

## 2. Product vision

A simple, reliable Wi-Fi remote that finds compatible devices on the local network, pairs with them, and presents familiar physical-remote controls in a clean Material 3 interface.

## 3. Goals

- Discover compatible Android TV / streaming devices on the local network.
- Allow refresh/rescan and manual IP entry.
- Pair with devices using their supported network-remote pairing mechanism.
- Remember paired devices securely on the phone.
- Provide a responsive remote interface based on the supplied Airtel Xstream remote layout.
- Clearly communicate scanning, pairing, connected, disconnected, unsupported, and error states.
- Build a protocol-adapter architecture that can support additional devices later.

## 4. Non-goals for MVP

- IR control.
- Bluetooth control.
- Controlling literally every TV/set-top box.
- Cloud control, remote access over the internet, or a hosted backend.
- User accounts, social features, ads, analytics, or telemetry.
- Firmware modification or bypassing device security.
- Guaranteeing power-on, power-off, channel, recording, or app-launch actions on devices that do not expose those capabilities.
- Voice transcription/keyboard input unless the chosen protocol explicitly supports it and it is included in a later milestone.

## 5. Target users and primary use cases

### Primary user
A person with an Android phone and a compatible Android TV/streaming box connected to the same Wi-Fi network.

### Use cases
1. Find a TV/box from the phone.
2. Select a discovered device.
3. Complete pairing using a PIN/code shown by the TV, if required.
4. Open the remote and navigate the TV UI.
5. Use media, volume, home, back, and other supported keys.
6. Reconnect to a previously paired device.
7. Troubleshoot a device that is visible but cannot be paired or controlled.
8. Manually add a device by IP when automatic discovery fails.

## 6. MVP scope and requirements

### 6.1 Find TVs screen

**Required**
- Screen title: `Find TVs`.
- Start local-network discovery when the screen opens, subject to Android permission requirements.
- Show a clear scanning state and a refresh action.
- Show discovered device name, IP address, and a device icon.
- Show connection/pairing status where known.
- Selecting a device opens its details/pairing flow.
- Provide `Add IP` for manual IP/host entry.
- Avoid showing MAC addresses by default; if shown in a diagnostic detail view, treat them as local device identifiers.
- Show empty, permission-denied, no-network, scan-failed, and no-compatible-device states.
- Explain that phone and TV generally need to be on the same local network.

**Acceptance criteria**
- Given a compatible device advertises a supported discovery service on the same LAN, the device appears in the list.
- Refresh restarts discovery without duplicating results.
- A device is not labelled “Ready” merely because it responds to a network scan.
- Manual IP entry validates input and attempts only supported discovery/connection checks.
- The app does not scan arbitrary public IP ranges or the internet.

### 6.2 Device details and pairing

**Required**
- Show device name, address, discovered service/protocol, and pairing state when available.
- Start the pairing handshake supported by the device adapter.
- If the TV displays a PIN, show a clear PIN-entry UI.
- Support cancellation, retry, timeout, and invalid-code feedback.
- Store pairing credentials/tokens in Android secure storage, never plain preferences or logs.
- On success, persist the device and open the remote.
- On failure, explain the likely next step without pretending pairing succeeded.

**Acceptance criteria**
- Pairing state transitions are explicit: `notPaired → pairing → paired` or `pairing → failed/cancelled`.
- Wrong PIN does not create a saved paired device.
- Credentials are not printed to logs, analytics, crash reports, or UI diagnostics.
- Reopening the app can reconnect using valid stored credentials.

### 6.3 Remote screen

**Visual direction**
- Simple, dark Material 3 UI.
- Charcoal/near-black background, standard Material icons, high-contrast labels.
- No gradients, neon effects, decorative waves, or unnecessary animations.
- Preserve the recognizable button grouping and order of the supplied Airtel Xstream physical remote.
- Fit common Android phone sizes; scrolling is acceptable on short screens, but primary navigation controls should remain easy to reach.

**Control groups**
1. Header: back, device name/status, optional connection menu.
2. Top row: Power, TV/Input, Mute.
3. Second row: Live, Record, Guide.
4. D-pad: Up, Down, Left, Right, OK.
5. Navigation row: Back, Assistant/voice action, Menu.
6. Vertical controls: Volume +/− and Channel +/−.
7. Home button.
8. App shortcuts: Netflix, YouTube, Prime Video.
9. Numeric keypad: 0–9.
10. Bottom function row: Mute and coloured/function key where supported.

**Functional requirements**
- Every button maps to a semantic command, not directly to protocol bytes.
- The active device's capability list determines whether a control is enabled.
- Provide pressed feedback and prevent accidental repeated commands from long taps unless repeat is explicitly supported.
- Display connection loss and attempt a bounded reconnect.
- Do not silently drop commands; show a useful error or connection state.
- App shortcut buttons must only be enabled if the target adapter can launch the relevant app reliably.
- Voice/assistant control must be capability-gated; do not imply microphone support if the protocol only supports a key event.

**Acceptance criteria**
- D-pad and OK work on the verified target device.
- Back and Home work on the verified target device.
- Unsupported buttons are disabled/hidden with a reason available to the user.
- Disconnection is reflected promptly and the UI does not continue to show a false connected state.
- Remote controls are accessible with TalkBack labels and adequate touch targets.

### 6.4 Settings and troubleshooting

MVP settings may be a simple dialog/sheet:
- Rescan devices.
- Add IP.
- Forget device.
- Show device/protocol diagnostics (non-secret).
- Troubleshooting guidance:
  - TV/box is powered on.
  - Phone and TV are on the same Wi-Fi/LAN.
  - Network remote control is enabled on the TV if required.
  - Complete the pairing code shown on the TV.
  - Guest Wi-Fi / AP isolation / VLAN separation may prevent discovery or control.

## 7. Compatibility model

Compatibility is not a single yes/no property. Track these independently:
- `discoverable`
- `protocolIdentified`
- `pairingSupported`
- `paired`
- `controlSupported`
- individual capabilities such as `navigation`, `media`, `volume`, `power`, `channel`, `appLaunch`, `voice`, `numericKeys`.

A device can be discoverable but not controllable. The UI must communicate that distinction.

## 8. Non-functional requirements

- **Reliability:** no crashes on common network changes; graceful timeout/retry behaviour.
- **Performance:** initial discovery feedback appears immediately; discovery runs asynchronously.
- **Privacy:** local-network-only operation; no account or cloud dependency.
- **Security:** encrypted/authenticated pairing where the target protocol provides it; secure credential storage.
- **Accessibility:** semantic labels, contrast, scalable text, minimum 48dp touch targets where practical.
- **Maintainability:** protocol adapters isolated from UI and domain logic.
- **Testability:** discovery, pairing state machine, command mapping, and capability gating covered by automated tests.

## 9. Platform and permissions

Android is the MVP platform. Implement only permissions required by the selected discovery mechanism and Android OS version. Explain permission rationale in context. Do not request location permission by habit; verify the current Android requirements for the actual APIs and target SDK. Handle Wi-Fi state changes and app lifecycle safely.

## 10. Success metrics

For a personal/open-source MVP, success is measured by:
- Airtel Xstream target discovery success on the test LAN.
- Pairing success rate across repeated attempts.
- D-pad / OK / Back / Home command success.
- Reconnection after app backgrounding or Wi-Fi interruption.
- Number of verified device/protocol combinations, not number of devices merely detected.
- No credentials or sensitive local identifiers in logs.

## 11. Risks and assumptions

- The screenshot shows an existing app discovering `XStream_Smart_Box_001` at a private LAN address. It does not prove which exact protocol is used.
- The pairing instructions in the screenshot mention enabling “Remote & Accessories” / “Network Remote Control” and entering a pairing code, but the exact protocol and service ports still need verification.
- Airtel Xstream hardware/software variants may differ.
- Android TV / Google TV remote protocols are not guaranteed to be enabled on every Android-based set-top box.
- Power, channel, record, guide, and app-launch actions may not be available through the network protocol.
- The physical remote layout is a UI reference, not proof that every physical key has a corresponding network command.

## 12. Release definition

MVP is ready when:
1. A verified Airtel Xstream model can be discovered.
2. The app can pair using its supported network flow.
3. D-pad, OK, Back, and Home work reliably.
4. Unsupported controls are honestly represented.
5. Stored pairing credentials are secure.
6. The app handles network loss and reconnection.
7. Core automated tests and the manual test plan pass.
8. README documents the tested device model, firmware, protocol, and known limitations.
