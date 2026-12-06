# Instructions for AI Coding Agents

You are implementing **WiFi Remote**, a Flutter Android-first Wi-Fi remote app. Read `PRD.md`, `ARCHITECTURE.md`, `DESIGN_SYSTEM.md`, `PROTOCOL_RESEARCH.md`, and `SECURITY_PRIVACY.md` before making changes.

## Hard rules

1. Do not invent protocol details, ports, key codes, pairing steps, or device capabilities.
2. Do not claim the Airtel Xstream box is controllable until the protocol is verified on the actual model.
3. Keep protocol code behind an adapter; widgets must never open sockets or encode protocol packets.
4. Use semantic commands (`RemoteKey.ok`) and capability gating.
5. Do not hardcode the sample IP `192.168.1.9`, MAC address, or device name as production configuration.
6. Never log pairing PINs, tokens, certificates, keys, or other secrets.
7. Do not add IR or Bluetooth support. The product is Wi-Fi only.
8. Do not add a backend/cloud service for MVP.
9. Follow the approved simple dark Material 3 design. No gradients, glow effects, or decorative backgrounds.
10. Add tests for new domain logic and important UI states.

## Workflow

- Inspect the existing project before editing.
- Make one small vertical slice at a time.
- State assumptions explicitly; if a missing fact blocks implementation, add a TODO and ask rather than fabricate.
- Prefer existing stable packages after checking current maintenance, platform support, and licensing.
- Keep dependencies minimal.
- Run `dart format`, `flutter analyze`, and relevant tests after changes.
- Update docs when behaviour or architecture changes.
- Do not silently delete existing user work.

## Code quality

- Use null safety and immutable domain models.
- Keep presentation, domain, data, and protocol layers separate.
- Use typed failures and explicit loading/empty/success/error states.
- Dispose network resources and subscriptions.
- Handle app lifecycle and network changes.
- Make controls accessible with semantic labels and adequate touch targets.
- Avoid premature abstraction, but preserve a clean protocol boundary.

## Definition of done

A task is complete only when:
- Implementation matches its acceptance criteria.
- Relevant tests pass.
- Formatting and analysis pass.
- Unsupported behaviour is clearly represented.
- Documentation is updated where necessary.
