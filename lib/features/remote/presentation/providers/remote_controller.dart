import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../protocols/remote_protocol.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/remote_session_state.dart';
import '../services/connection_notification_service.dart';

/// Manages the lifecycle and command dispatch of a [RemoteSession].
final class RemoteController
    extends AutoDisposeFamilyNotifier<RemoteSessionState, DeviceDescriptor> {
  RemoteController({this.maxReconnectAttempts = 5});

  final int maxReconnectAttempts;

  RemoteSession? _session;
  StreamSubscription<DeviceConnectionState>? _stateSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  AudioRecorder? _recorder;
  late ConnectionNotificationService _notificationService;
  _AppLifecycleObserver? _lifecycleObserver;
  bool _disposed = false;
  bool _isReconnecting = false;

  @override
  RemoteSessionState build(DeviceDescriptor arg) {
    _disposed = false;
    _notificationService = ref.read(connectionNotificationServiceProvider);
    _attachLifecycleObserver();
    ref.onDispose(() {
      _disposed = true;
      _detachLifecycleObserver();
      unawaited(_connectivitySub?.cancel());
      _connectivitySub = null;
      _dismissNotification();
      unawaited(_disposeSession());
    });
    _listenConnectivity();
    unawaited(connect());
    return RemoteConnecting(arg);
  }

  void _attachLifecycleObserver() {
    try {
      final observer = _AppLifecycleObserver(_onAppResumed);
      WidgetsBinding.instance.addObserver(observer);
      _lifecycleObserver = observer;
    } catch (_) {
      // Ignore if WidgetsBinding is unavailable in plain unit tests.
    }
  }

  void _detachLifecycleObserver() {
    final observer = _lifecycleObserver;
    _lifecycleObserver = null;
    if (observer == null) return;
    try {
      WidgetsBinding.instance.removeObserver(observer);
    } catch (_) {}
  }

  void _onAppResumed() {
    if (_disposed || _isReconnecting) return;
    if (state is! RemoteConnected) {
      unawaited(connect(emitDisconnectedOnError: false));
    }
  }

  void _listenConnectivity() {
    try {
      _connectivitySub = ref.read(connectivityStreamProvider).listen(
        (results) {
          if (_disposed) return;
          final hasWifi = results.contains(ConnectivityResult.wifi) ||
              results.contains(ConnectivityResult.ethernet);
          if (!hasWifi) {
            if (state is RemoteConnected || state is RemoteConnecting) {
              unawaited(_disposeSession());
              state = RemoteReconnecting(
                device: arg,
                attempt: 1,
                maxAttempts: maxReconnectAttempts,
              );
            }
          } else if (state is RemoteReconnecting && !_isReconnecting) {
            unawaited(_attemptBoundedReconnect());
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      // Ignore if connectivity stream is unavailable in tests.
    }
  }

  Future<void> connect({bool emitDisconnectedOnError = true}) async {
    await _disposeSession();
    if (_disposed) return;
    if (emitDisconnectedOnError) {
      state = RemoteConnecting(arg);
    }

    final registry = ref.read(protocolRegistryProvider);
    final credentialStore = ref.read(secureCredentialStoreProvider);

    final protocolId = arg.protocolId;
    final protocol = protocolId == null ? null : registry.byId(protocolId);
    if (!arg.isProtocolSupported || protocol == null) {
      if (emitDisconnectedOnError) {
        state = RemoteDisconnected(
          device: arg,
          failure: const UnsupportedProtocol(),
        );
      }
      return;
    }

    try {
      final secret = await credentialStore.readSecret(arg.id);
      final session = await protocol.connect(arg, secretCredential: secret);
      if (_disposed) {
        await session.disconnect();
        return;
      }
      _session = session;
      _stateSub = session.connectionState.listen(_onConnectionStateChanged);
      state = RemoteConnected(
        device: arg,
        capabilities: session.capabilities,
      );
      _showConnectedNotification();
    } on AppFailure catch (failure) {
      if (emitDisconnectedOnError && !_disposed) {
        state = RemoteDisconnected(device: arg, failure: failure);
      }
    } catch (error) {
      AppLogger.error('Remote', 'Connect failed id=${arg.id}', error);
      if (emitDisconnectedOnError && !_disposed) {
        state = RemoteDisconnected(
          device: arg,
          failure: const TransportDisconnected(),
        );
      }
    }
  }

  Future<void> sendKey(RemoteKey key) async {
    final current = state;
    final session = _session;
    if (current is! RemoteConnected || session == null) {
      return;
    }

    if (!current.capabilities.supportsKey(key)) {
      state = current.copyWith(lastCommandError: const CommandUnsupported());
      return;
    }

    try {
      await session.sendKey(key);
      if (current.lastCommandError != null) {
        state = current.copyWith(clearError: true);
      }
    } on AppFailure catch (failure) {
      state = current.copyWith(lastCommandError: failure);
    } catch (_) {
      AppLogger.warn('Remote', 'Command failed key=${key.name}');
      state = current.copyWith(lastCommandError: const CommandTimeout());
    }
  }

  Future<void> launchApp(String appId) async {
    final current = state;
    final session = _session;
    if (current is! RemoteConnected || session == null) {
      return;
    }

    if (!current.capabilities.supportsApp(appId)) {
      state = current.copyWith(lastCommandError: const CommandUnsupported());
      return;
    }

    try {
      await session.launchApp(appId);
    } on AppFailure catch (failure) {
      state = current.copyWith(lastCommandError: failure);
    } catch (_) {
      state = current.copyWith(lastCommandError: const CommandTimeout());
    }
  }

  Future<void> toggleVoice() async {
    final current = state;
    final session = _session;
    if (current is! RemoteConnected || session == null) return;

    if (!current.capabilities.supportsVoice) {
      state = current.copyWith(lastCommandError: const CommandUnsupported());
      return;
    }

    if (current.isVoiceListening) {
      await _stopVoice();
      return;
    }

    final recorder = _recorder ??= AudioRecorder();
    final hasPermission = await recorder.hasPermission();
    if (!hasPermission) {
      state = current.copyWith(
        lastCommandError: const MicrophonePermissionDenied(
          diagnosticDetail: 'Microphone permission denied',
        ),
      );
      return;
    }

    try {
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 8000,
          numChannels: 1,
        ),
      );
      state = current.copyWith(isVoiceListening: true, clearError: true);
      final started = await session.startVoiceStream(stream);
      if (!started) {
        await _stopVoice();
        final latest = state;
        if (latest is RemoteConnected) {
          state = latest.copyWith(
            isVoiceListening: false,
            lastCommandError: const CommandUnsupported(
              diagnosticDetail: 'TV did not open a voice session',
            ),
          );
        }
      }
    } catch (error) {
      AppLogger.warn('Remote', 'Voice start failed: $error');
      await _stopVoice();
    }
  }

  Future<void> _stopVoice() async {
    await _recorder?.stop();
    await _session?.stopVoiceStream();
    final current = state;
    if (current is RemoteConnected && current.isVoiceListening) {
      state = current.copyWith(isVoiceListening: false);
    }
  }

  void _onConnectionStateChanged(DeviceConnectionState next) {
    if (_disposed) return;
    if (next == DeviceConnectionState.disconnected ||
        next == DeviceConnectionState.error) {
      unawaited(_attemptBoundedReconnect());
    }
  }

  Future<void> _attemptBoundedReconnect() async {
    if (_isReconnecting || _disposed) return;
    _isReconnecting = true;
    try {
      for (var attempt = 1; attempt <= maxReconnectAttempts; attempt++) {
        if (_disposed) return;
        state = RemoteReconnecting(
          device: arg,
          attempt: attempt,
          maxAttempts: maxReconnectAttempts,
        );
        await Future<void>.delayed(Duration(milliseconds: 800 * attempt));
        if (_disposed) return;

        bool hasWifi = true;
        try {
          hasWifi = await ref.read(wifiCheckProvider)();
        } catch (_) {}
        if (!hasWifi) continue;

        await connect(emitDisconnectedOnError: false);
        if (state is RemoteConnected) return;
      }
      if (!_disposed) {
        _dismissNotification();
        state = RemoteDisconnected(
          device: arg,
          failure: const TransportDisconnected(),
        );
      }
    } finally {
      _isReconnecting = false;
    }
  }

  void clearCommandError() {
    final current = state;
    if (current is RemoteConnected && current.lastCommandError != null) {
      state = current.copyWith(clearError: true);
    }
  }

  Future<void> disconnect({bool emitDisconnected = false}) async {
    _disposed = true;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    _dismissNotification();
    await _disposeSession();
    if (emitDisconnected) {
      state = RemoteDisconnected(device: arg);
    }
  }

  void _showConnectedNotification() {
    _notificationService.setActionHandler((action) async {
      switch (action) {
        case RemoteNotificationAction.volumeDown:
          await sendKey(RemoteKey.volumeDown);
        case RemoteNotificationAction.volumeUp:
          await sendKey(RemoteKey.volumeUp);
        case RemoteNotificationAction.disconnect:
          await disconnect(emitDisconnected: true);
      }
    });
    unawaited(_notificationService.showConnected(deviceName: arg.displayName));
  }

  void _dismissNotification() {
    _notificationService.setActionHandler(null);
    unawaited(_notificationService.dismiss());
  }

  Future<void> _disposeSession() async {
    await _stopVoice();
    await _recorder?.dispose();
    _recorder = null;
    await _stateSub?.cancel();
    _stateSub = null;
    final session = _session;
    _session = null;
    if (session != null) {
      await session.disconnect();
    }
  }
}

final class _AppLifecycleObserver with WidgetsBindingObserver {
  _AppLifecycleObserver(this._onResumed);

  final VoidCallback _onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onResumed();
    }
  }
}
