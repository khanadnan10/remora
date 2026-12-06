import 'package:flutter/services.dart';

/// Quick actions exposed on the ongoing Android connection notification.
enum RemoteNotificationAction {
  volumeDown,
  volumeUp,
  disconnect,
}

/// Manages the ongoing connected-TV notification and dispatches quick actions.
abstract interface class ConnectionNotificationService {
  Future<void> showConnected({required String deviceName});

  Future<void> dismiss();

  void setActionHandler(
    Future<void> Function(RemoteNotificationAction action)? handler,
  );
}

/// Android `MethodChannel` implementation backed by `MainActivity`.
final class MethodChannelConnectionNotificationService
    implements ConnectionNotificationService {
  MethodChannelConnectionNotificationService({
    MethodChannel channel = const MethodChannel(
      'com.remora/connection_notification',
    ),
  }) : _channel = channel {
    _channel.setMethodCallHandler(_onMethodCall);
  }

  final MethodChannel _channel;
  Future<void> Function(RemoteNotificationAction action)? _actionHandler;

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method != 'onAction') return null;
    final handler = _actionHandler;
    if (handler == null) return null;

    final action = switch (call.arguments) {
      'volume_down' => RemoteNotificationAction.volumeDown,
      'volume_up' => RemoteNotificationAction.volumeUp,
      'disconnect' => RemoteNotificationAction.disconnect,
      _ => null,
    };
    if (action != null) {
      await handler(action);
    }
    return null;
  }

  @override
  void setActionHandler(
    Future<void> Function(RemoteNotificationAction action)? handler,
  ) {
    _actionHandler = handler;
  }

  @override
  Future<void> showConnected({required String deviceName}) async {
    try {
      await _channel.invokeMethod<void>(
        'showConnectedNotification',
        {'deviceName': deviceName},
      );
    } on MissingPluginException {
      // No-op on platforms without native implementation or in tests.
    } on PlatformException {
      // Best-effort notification; never block remote control.
    }
  }

  @override
  Future<void> dismiss() async {
    try {
      await _channel.invokeMethod<void>('dismissConnectedNotification');
    } on MissingPluginException {
      // No-op on platforms without native implementation or in tests.
    } on PlatformException {
      // Best-effort cleanup.
    }
  }
}
