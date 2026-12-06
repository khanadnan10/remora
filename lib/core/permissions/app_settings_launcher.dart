import 'package:flutter/services.dart';

/// Opens the system App Settings screen on Android so the user can grant
/// microphone permission if it was previously denied.
abstract final class AppSettingsLauncher {
  static const MethodChannel _channel = MethodChannel('com.remora/settings');

  static Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<bool>('openAppSettings');
    } catch (_) {
      // Ignore on unsupported platforms/tests.
    }
  }
}
