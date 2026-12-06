# Master Prompt for a Vibe-Coded Build

Act as a senior Flutter engineer and product-minded architect. Build the WiFi Remote application from this repository's documentation.

Start by reading:
- `PRD.md`
- `ARCHITECTURE.md`
- `DESIGN_SYSTEM.md`
- `PROTOCOL_RESEARCH.md`
- `ROADMAP.md`
- `SECURITY_PRIVACY.md`
- `AGENTS.md`

## First response

Before writing code:
1. Inspect the repository and report its current state.
2. Identify which facts are verified and which remain unknown.
3. Propose the smallest next implementation slice.
4. Do not generate a fake network protocol implementation.

## Build order

1. Create the Flutter app shell, Material 3 dark theme, navigation, and responsive screen scaffolds.
2. Build Find TVs with a repository interface and clearly marked mock data for UI development only.
3. Build the Remote screen from `DESIGN_SYSTEM.md`, using semantic command models and a mock session for widget tests.
4. Complete the target protocol research spike.
5. Implement real discovery and pairing only after the protocol is verified.
6. Implement the protocol adapter and test it on the actual Airtel Xstream model.
7. Gate every remote button by the verified capabilities.
8. Add persistence, secure credential storage, reconnect, and error handling.
9. Run formatting, static analysis, unit/widget/integration tests.

## UI requirements

- Simple dark Material 3.
- Charcoal surfaces and standard icons.
- No gradients, glows, waves, or decorative visuals.
- Two main screens: Find TVs and Remote, with a pairing flow when needed.
- Remote control layout follows the supplied physical remote.
- Responsive layout with scrolling on smaller screens.

## Technical requirements

- Flutter / Dart.
- Riverpod for state management unless the repository already has a consistent alternative.
- Feature-first Clean Architecture, pragmatically applied.
- Wi-Fi only: no IR and no Bluetooth.
- No backend or cloud in MVP.
- Protocol adapters must expose capabilities and semantic key commands.
- Securely store pairing secrets.
- No hardcoded sample IP/MAC/device values.

## Output expectations

For each milestone:
- Summarize files changed.
- Explain implementation decisions and assumptions.
- List commands run and test results.
- Identify blockers and unverified functionality.
- Update `ROADMAP.md`.

Do not mark a feature complete merely because its UI exists. Real device functionality requires a successful hardware test.
