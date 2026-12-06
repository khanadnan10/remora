# Protocol Research and Technical Spike

## Purpose

Determine the exact Wi-Fi control protocol used by the target Airtel Xstream Smart Box before implementing the remote command layer.

## Verified Protocol Profile (2026-12-06)

- **Service discovery type:** `_androidtvremote2._tcp.local.` (verified via `dns-sd -B _services._dns-sd._udp` on 2026-12-06).
- **Protocol family:** Android TV Remote Protocol v2 (mTLS + varint-delimited Protobuf over TCP).
- **Ports:** `6467` (pairing handshake & 6-character hex PIN verification), `6466` (remote control session).
- **Transport & security:** Mutual TLS (mTLS) with locally generated client X.509 RSA-2048 certificate and trust-on-first-use server certificate pinning in Android Keystore-backed storage.
- **Note:** `_googlecast._tcp.local.` was also observed on the same LAN. Live/Record/Guide/App-launch/Power behavior on the exact Airtel Xstream firmware remains to be hardware-tested in Phase 5.

## Evidence currently available

From the user's existing remote app screenshot:
- Device display name: `XStream_Smart_Box_001`
- Example private IP shown: `192.168.1.9`
- The app describes discovery as searching for Android TVs.
- Troubleshooting text asks the user to enable `Remote & Accessories` and `Network Remote Control`, then enter a pairing code shown on the TV.
- The UI has an `Add IP` fallback.

This evidence suggests a network remote pairing workflow, but it does **not** conclusively identify the exact protocol, ports, transport, authentication, or command mapping.

## Hypotheses to verify

Possible protocol families include Android TV / Google TV remote-control services or a vendor-specific service. Do not assume the standard Google TV Remote Protocol is present just because the device is Android-based.

## Spike checklist

1. Record exact Airtel box model number, Android/firmware version, and build number.
2. Confirm the TV/box and phone are on the same LAN and not isolated guest networks.
3. Inspect the existing app's connection/pairing behaviour through normal UI use.
4. Observe advertised DNS-SD/mDNS services using a safe local discovery tool.
5. Identify the service type, hostname, port, and TXT metadata where advertised.
6. Determine whether pairing uses a PIN, certificate exchange, token, or another mechanism.
7. Verify whether the protocol uses TLS and how credentials are stored.
8. Pair using a minimal test client or a well-understood library, where licensing and platform support permit.
9. Test a minimal set: Up, Down, Left, Right, OK, Back, Home.
10. Test whether volume, mute, power, app launch, numeric keys, channel, Live, Record, and Guide are exposed.
11. Document reconnect behaviour and whether the device's IP changes.
12. Record a verified protocol profile with test results and known limitations.

## Required output from spike

Create a protocol profile containing:
- Device model and firmware/build.
- Service discovery type/name.
- Host/port details.
- Transport and security model.
- Pairing sequence.
- Credential persistence requirements.
- Supported key codes/actions.
- Unsupported actions.
- Reconnect behaviour.
- Test evidence and date.

## Safety and implementation rules

- Only inspect devices on the user's own network with authorization.
- Do not bypass pairing or device authentication.
- Do not brute-force credentials or scan broad port ranges.
- Never hardcode the screenshot's example IP/MAC.
- Do not put pairing PINs or credentials in source control or logs.
- If the device does not expose a supported network control interface, state that limitation. Do not fake a successful remote.
