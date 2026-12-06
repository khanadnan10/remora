import '../../../features/devices/domain/device_models.dart';

/// Maps semantic [RemoteKey] values to Android `KeyEvent` keycodes used by
/// Android TV Remote Protocol v2 (`RemoteKeyInject`).
abstract final class AndroidTvKeycodes {
  static const Map<RemoteKey, int> keyMap = {
    RemoteKey.up: 19,
    RemoteKey.down: 20,
    RemoteKey.left: 21,
    RemoteKey.right: 22,
    RemoteKey.ok: 23,
    RemoteKey.back: 4,
    RemoteKey.home: 3,
    RemoteKey.menu: 82,
    RemoteKey.volumeUp: 24,
    RemoteKey.volumeDown: 25,
    RemoteKey.mute: 164,
    RemoteKey.channelUp: 166,
    RemoteKey.channelDown: 167,
    RemoteKey.power: 26,
    RemoteKey.input: 178,
    RemoteKey.live: 170,
    RemoteKey.guide: 172,
    RemoteKey.playPause: 85,
    RemoteKey.assistant: 219,
    RemoteKey.digit0: 7,
    RemoteKey.digit1: 8,
    RemoteKey.digit2: 9,
    RemoteKey.digit3: 10,
    RemoteKey.digit4: 11,
    RemoteKey.digit5: 12,
    RemoteKey.digit6: 13,
    RemoteKey.digit7: 14,
    RemoteKey.digit8: 15,
    RemoteKey.digit9: 16,
    RemoteKey.red: 183,
    RemoteKey.green: 184,
    RemoteKey.yellow: 185,
    RemoteKey.blue: 186,
  };

  static const Map<String, String> appDeepLinks = {
    RemoteAppIds.netflix: 'https://www.netflix.com/title',
    RemoteAppIds.youtube: 'https://www.youtube.com',
    RemoteAppIds.primeVideo: 'https://app.primevideo.com',
  };

  /// Conservative baseline capabilities for Android TV Remote v2;
  /// `record` and `supportsVoice` remain disabled until verified on hardware.
  static DeviceCapabilities defaultCapabilities() => DeviceCapabilities(
        supportedKeys: keyMap.keys.toSet(),
        supportedApps: appDeepLinks.keys.toSet(),
        supportsTextInput: false,
        supportsVoice: false,
      );
}
