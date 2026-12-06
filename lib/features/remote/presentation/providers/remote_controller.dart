import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../protocols/remote_protocol.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/remote_session_state.dart';

/// Manages the lifecycle and command dispatch of a [RemoteSession].
final class RemoteController
    extends AutoDisposeFamilyNotifier<RemoteSessionState, DeviceDescriptor> {
  RemoteController({this.maxReconnectAttempts = 3});

  final int maxReconnectAttempts;

  RemoteSession? _session;
  StreamSubscription<DeviceConnectionState>? _stateSub;
  AudioRecorder? _recorder;

  @override
  RemoteSessionState build(DeviceDescriptor arg) {
    ref.onDispose(_disposeSession);
    unawaited(connect());
    return RemoteConnecting(arg);
  }

  Future<void> connect() async {
    await _disposeSession();
    state = RemoteConnecting(arg);

    final registry = ref.read(protocolRegistryProvider);
    final credentialStore = ref.read(secureCredentialStoreProvider);

    final protocolId = arg.protocolId;
    final protocol = protocolId == null ? null : registry.byId(protocolId);
    if (!arg.isProtocolSupported || protocol == null) {
      state = RemoteDisconnected(
        device: arg,
        failure: const UnsupportedProtocol(),
      );
      return;
    }

    try {
      final secret = await credentialStore.readSecret(arg.id);
      final session = await protocol.connect(arg, secretCredential: secret);
      _session = session;
      _stateSub = session.connectionState.listen(_onConnectionStateChanged);
      state = RemoteConnected(
        device: arg,
        capabilities: session.capabilities,
      );
    } on AppFailure catch (failure) {
      state = RemoteDisconnected(device: arg, failure: failure);
    } catch (error) {
      AppLogger.error('Remote', 'Connect failed id=${arg.id}', error);
      state = RemoteDisconnected(
        device: arg,
        failure: const TransportDisconnected(),
      );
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
        lastCommandError: const NetworkPermissionDenied(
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
    if (next == DeviceConnectionState.disconnected ||
        next == DeviceConnectionState.error) {
      unawaited(_attemptBoundedReconnect());
    }
  }

  Future<void> _attemptBoundedReconnect() async {
    for (var attempt = 1; attempt <= maxReconnectAttempts; attempt++) {
      state = RemoteReconnecting(
        device: arg,
        attempt: attempt,
        maxAttempts: maxReconnectAttempts,
      );
      await Future<void>.delayed(Duration(milliseconds: 500 * attempt));
      await connect();
      if (state is RemoteConnected) return;
    }
    state = RemoteDisconnected(
      device: arg,
      failure: const TransportDisconnected(),
    );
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
