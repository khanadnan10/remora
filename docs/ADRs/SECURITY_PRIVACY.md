# Security and Privacy

## Product promise

MVP is designed for local-network control. No account, cloud relay, remote analytics, or telemetry is required.

## Data collected/stored

Potentially stored locally:
- Device display name.
- Device identifier and last known IP.
- Protocol identifier and non-secret capability metadata.
- Pairing credential/token, only if required by the protocol.

Do not collect:
- User account details.
- Location history.
- Browsing or viewing history.
- TV content.
- Credentials unrelated to pairing.

## Security requirements

- Use the target protocol's official authenticated pairing flow.
- Never bypass PIN/certificate pairing.
- Store secrets using Android Keystore-backed secure storage.
- Do not log PINs, tokens, private keys, certificates, or credential payloads.
- Do not include secrets in crash reports.
- Clear credentials when the user forgets a device.
- Use TLS/authenticated transport where the protocol supports/requires it.
- Validate user-entered IP/host input.
- Limit discovery to the local network and protocol-defined services.
- Do not expose a local server or open inbound port unless a future feature explicitly requires it.

## Permissions

Request only permissions required by the selected Android APIs and target SDK. Explain why they are needed. Do not request broad location access unless current Android platform requirements for the chosen discovery mechanism make it necessary.

## Privacy UX

Provide a short privacy explanation in Settings:
- Discovery happens on the local network.
- Pairing credentials remain on the phone.
- No cloud account is used in MVP.
- Forget Device removes saved device information and associated credentials.
