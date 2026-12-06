# Roadmap and Implementation Tasks

## Phase 0 — Verify the target protocol (in progress — service verified)

- [ ] Capture exact Airtel Xstream model and firmware/build.
- [x] Verify local discovery service and metadata (`_androidtvremote2._tcp.local.` verified 2026-12-06).
- [x] Identify pairing protocol and security requirements (Android TV Remote v2: mTLS + SHA-256 PIN on port 6467, control on port 6466).
- [ ] Verify D-pad, OK, Back, Home with a minimal test on physical box.
- [ ] Verify optional commands and capability list on physical box.
- [x] Write initial protocol profile in `PROTOCOL_RESEARCH.md`.

**Exit condition:** A documented, repeatable connection and at least one verified command on the target device.

## Phase 1 — Flutter foundation

- [ ] Create Flutter app and configure Android package ID.
- [ ] Enable Material 3 dark theme.
- [ ] Add routing between Find TVs, Pairing, and Remote.
- [ ] Add Riverpod (or selected state-management library).
- [ ] Add linting, formatting, and basic CI.
- [ ] Add app-level error and logging conventions.

## Phase 2 — Discovery

- [ ] Implement permission/network-state handling required by chosen discovery API.
- [ ] Implement protocol-specific mDNS/NSD discovery.
- [ ] Add refresh, timeout, cancellation, and deduplication.
- [ ] Add manual IP entry.
- [ ] Build device list and empty/error states.
- [ ] Add unit tests for parsing and deduplication.

## Phase 3 — Pairing and persistence

- [ ] Implement pairing state machine.
- [ ] Implement PIN UI only if required by verified protocol.
- [ ] Implement secure credential storage.
- [ ] Add saved-device list/reconnect.
- [ ] Add Forget Device.
- [ ] Test invalid PIN, timeout, cancellation, and credential removal.

## Phase 4 — Remote UI and command layer

- [ ] Build remote layout to approved design.
- [ ] Implement semantic `RemoteKey` commands.
- [ ] Implement verified protocol adapter.
- [ ] Add capability-based button enablement.
- [ ] Implement connection state and bounded reconnect.
- [ ] Add haptics only if enabled by product settings; default off or subtle.
- [ ] Add widget tests for controls and capability gating.

## Phase 5 — Validation and release

- [ ] Run test plan on target Airtel box.
- [ ] Test after app restart and Wi-Fi change.
- [ ] Test small-screen and accessibility behaviour.
- [ ] Verify no secrets in logs.
- [ ] Document exact tested hardware/firmware and limitations.
- [ ] Build signed Android release.

## Suggested first coding milestone

Do not start by building every button. First implement:
1. Flutter app shell and dark Material 3 theme.
2. Find TVs screen with mock data.
3. Protocol research spike in parallel.
4. Replace mock discovery only after service details are verified.
