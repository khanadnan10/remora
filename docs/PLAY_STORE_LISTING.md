# Google Play Store Listing & Release Checklist

## Store Listing

- **App name (30 chars max):** `Remora: WiFi TV Remote` (22 chars)
- **Short description (80 chars max):**
  `Fast, private Wi-Fi remote for Android TV & Google TV with voice search.` (72 chars)
- **Full description:**

```text
Control your Android TV or Google TV from your phone over local Wi-Fi — no account, no cloud relay, and no ads.

Key Features
• Automatic Wi-Fi Discovery: Finds compatible Android TV and Google TV devices on your local network, plus manual IP entry.
• Full Remote Controls: D-pad navigation, Back, Home, Volume, Mute, Channel, Media playback, and quick app shortcuts.
• Voice Assistant Search: Tap Assistant to stream voice commands directly to your TV over local Wi-Fi.
• Quick Notification Controls: Adjust volume (Vol - / Vol +) or disconnect right from your notification shade while connected.
• Saved TVs & Nicknames: Quick reconnect, custom device nicknames, and swipe-to-remove.
• Private by Design: Local-only Wi-Fi communication. Pairing credentials stay in Android Keystore-backed storage on your device.

Requirements
• Your phone and TV must be on the same Wi-Fi network (AP isolation and VPNs may block local discovery).
• Compatible with Android TV and Google TV devices supporting Android TV Remote v2.
```

## Google Play Console Declarations

- **Data Safety:**
  - Data collected: **None** (no analytics, telemetry, ads, or cloud servers).
  - Data shared with third parties: **None**.
  - Audio (`RECORD_AUDIO`): Used only when the user taps Assistant; streamed strictly over local Wi-Fi to the paired TV and never stored or sent to external servers.
- **Foreground Service (`connectedDevice`):**
  - Used only while actively connected to a TV to keep the local Wi-Fi control socket alive and show `Vol -`, `Vol +`, and `Disconnect` notification actions.
- **Privacy Policy URL:**
  - Host a static Privacy Policy page matching `About & Privacy` in the app and link it in Play Console (required because `RECORD_AUDIO` is declared in `AndroidManifest.xml`).

## Pre-Upload Checklist

1. **Verify `applicationId`:** Currently `com.remora.remora` in `android/app/build.gradle` (cannot be changed after first Play Store upload).
2. **Generate an upload keystore (once):**
   ```sh
   keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. **Create `android/key.properties`** from `android/key.properties.example` (gitignored).
4. **Run checks & build App Bundle:**
   ```sh
   make check
   make aab
   ```
   Upload `build/app/outputs/bundle/release/app-release.aab` and symbols from `build/debug-info/` to Play Console.
