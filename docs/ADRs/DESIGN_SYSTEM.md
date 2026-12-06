# Design System

## Direction

Simple, familiar Android Material 3. Dark theme. The supplied physical Airtel Xstream remote defines the control order and grouping. The approved mockup defines the app's visual direction.

Do not add gradients, glowing rings, decorative wave backgrounds, elaborate animations, or ornamental graphics.

## Theme

- Material 3 (`useMaterial3: true`).
- Background: near-black / charcoal.
- Surface: slightly lighter charcoal.
- Primary accent: restrained blue or Material theme primary.
- Text: high-contrast white; secondary text: muted grey.
- Error: standard Material error colour.
- Success: standard green status indicator.

Use theme tokens rather than hardcoded colours throughout widgets.

## Typography

- Use Material default typography initially.
- Screen titles: `titleLarge`.
- Device names: `titleMedium`.
- Button labels: `labelLarge`.
- IP/status/secondary text: `bodySmall` or `bodyMedium`.

## Components

### App bar
- Standard Material `AppBar`.
- Find TVs: Wi-Fi/search icon, title, refresh action.
- Remote: back action, device name/status, optional power action only if supported.

### Device card
- Rounded Material card.
- TV/monitor icon.
- Device name.
- IP address as secondary line.
- Trailing chevron and optional status indicator.
- Avoid displaying MAC address in the main list.

### Remote buttons
- Rounded rectangle or circular Material button.
- Consistent size, spacing, elevation, and pressed state.
- Standard Material icons where possible.
- Button labels remain visible for ambiguous functions.
- Minimum 48dp touch target; larger for D-pad.
- Use `Tooltip` and semantic labels.

### D-pad
- Circular/compact directional cluster.
- Four directional actions around a central OK button.
- Ensure each direction is a distinct hit target.
- Do not use a single gesture surface unless directional semantics and accessibility remain clear.

### Remote layout
Preserve the supplied physical remote order:
1. Power / Input / Mute
2. Live / Record / Guide
3. D-pad + OK
4. Back / Assistant / Menu
5. Volume / Home / Channel
6. Netflix / YouTube / Prime Video
7. Numeric keypad
8. Mute / colour function keys

Use a scrollable body on smaller devices. Do not shrink buttons to unusable sizes to force everything onto one screen.

## Screens

### Find TVs
- App bar title `Find TVs`.
- Scanning indicator and concise helper text.
- Refresh action.
- Discovered devices list.
- `Add IP` action.
- Troubleshooting panel can be collapsible or a help sheet; keep the initial screen uncluttered.
- Empty state with retry.

### Pairing
- Device name and IP.
- Explain that a code may appear on the TV.
- PIN input only when the adapter's pairing protocol requires it.
- Pair / Cancel actions.
- Clear error state.

### Remote
- Device name and connection status.
- Physical-remote-inspired controls.
- Disable unsupported controls and provide an explanation.
- Connection-loss banner/snackbar and retry.

## Interaction

- Short Material pressed-state feedback.
- No decorative motion.
- Disable controls during a disconnected state, except reconnect/navigation actions.
- Avoid accidental double sends; debounce only where appropriate and do not debounce repeated D-pad events incorrectly.
- Support TalkBack and scalable text.

## Responsive rules

- Use `LayoutBuilder` and constraints rather than fixed screen coordinates.
- Keep remote control groups centered with a sensible maximum width.
- Scroll vertically on short screens.
- Test narrow Android phones, large phones, and large text settings.
