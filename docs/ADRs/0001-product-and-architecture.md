# ADR 0001: Product scope and architecture

- **Status:** Accepted for MVP
- **Date:** 2026-12-06

## Context

The user wants a Wi-Fi-only mobile remote for an Airtel Xstream Smart Box, with a simple Material UI based on the supplied physical remote and existing discovery-app screenshots.

## Decision

- Build Android-first with Flutter.
- Use a simple dark Material 3 design.
- Keep the MVP local-network-only with no backend/cloud.
- Separate discovery, pairing, device persistence, and remote commands.
- Use protocol adapters and semantic commands.
- Make capabilities device-specific and explicit.
- Verify the actual Airtel box protocol before implementing the real command transport.

## Consequences

Positive:
- UI can be developed and tested before protocol implementation.
- Additional devices can be added through adapters.
- Unsupported buttons are not falsely advertised.
- No cloud infrastructure is needed.

Trade-offs:
- Universal compatibility cannot be guaranteed.
- Protocol research is a blocking dependency for real hardware control.
- Some physical remote functions may not be exposed over Wi-Fi.
