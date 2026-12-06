# Test Plan

## 1. Unit tests

- Device endpoint parsing.
- Discovery result deduplication.
- Device identity independent of transient IP.
- Protocol registry selection.
- Pairing state transitions.
- Capability mapping.
- Semantic key-to-protocol command mapping.
- Retry/timeout policies.
- Secure-storage wrapper behaviour (mocked).

## 2. Widget tests

### Find TVs
- Scanning state appears.
- Discovered device card displays name and IP.
- Refresh invokes discovery again.
- Empty state and retry appear.
- Manual IP validation works.
- Unsupported device is not presented as controllable.

### Pairing
- PIN field appears only when required.
- Invalid PIN error appears.
- Pairing progress and cancellation work.
- Successful pairing navigates to Remote.

### Remote
- All expected button groups render.
- Buttons expose semantic labels.
- Unsupported capabilities are disabled/hidden.
- Disconnected state disables command buttons.
- Connection status updates correctly.

## 3. Integration tests on real hardware

Record model, firmware/build, phone model, Android version, router/network setup, and date for each run.

- Discover target on same Wi-Fi.
- Refresh and rediscover.
- Pair with correct PIN.
- Reject incorrect PIN.
- Connect after app restart.
- D-pad directions and OK.
- Back and Home.
- Volume and mute, if supported.
- Power, channel, app shortcuts, numeric keys, Live, Record, Guide, if supported.
- Background and resume.
- Wi-Fi disconnect/reconnect.
- Router DHCP address change.
- Forget device and confirm credentials are removed.

## 4. Network edge cases

- Phone on mobile data only.
- TV powered off.
- Different Wi-Fi networks.
- Guest network / AP isolation.
- Device IP changes.
- Discovery service unavailable.
- Pairing service timeout.
- Connection drops during command.
- Device restarts during an active session.

## 5. Release gates

- No critical crash or credential leakage.
- Pairing and core navigation pass on the documented target.
- Unsupported actions are not represented as working.
- User-facing error states are understandable.
- Test results and device compatibility notes are documented.
