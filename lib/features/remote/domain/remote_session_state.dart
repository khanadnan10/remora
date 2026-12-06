import '../../../core/errors/app_failure.dart';
import '../../devices/domain/device_models.dart';

/// Explicit state for an active remote control session.
sealed class RemoteSessionState {
  const RemoteSessionState();
}

final class RemoteConnecting extends RemoteSessionState {
  const RemoteConnecting(this.device);

  final DeviceDescriptor device;
}

final class RemoteConnected extends RemoteSessionState {
  const RemoteConnected({
    required this.device,
    required this.capabilities,
    this.isVoiceListening = false,
    this.lastCommandError,
  });

  final DeviceDescriptor device;
  final DeviceCapabilities capabilities;
  final bool isVoiceListening;
  final AppFailure? lastCommandError;

  RemoteConnected copyWith({
    bool? isVoiceListening,
    AppFailure? lastCommandError,
    bool clearError = false,
  }) {
    return RemoteConnected(
      device: device,
      capabilities: capabilities,
      isVoiceListening: isVoiceListening ?? this.isVoiceListening,
      lastCommandError:
          clearError ? null : (lastCommandError ?? this.lastCommandError),
    );
  }
}

final class RemoteReconnecting extends RemoteSessionState {
  const RemoteReconnecting({
    required this.device,
    required this.attempt,
    required this.maxAttempts,
  });

  final DeviceDescriptor device;
  final int attempt;
  final int maxAttempts;
}

final class RemoteDisconnected extends RemoteSessionState {
  const RemoteDisconnected({
    required this.device,
    this.failure,
  });

  final DeviceDescriptor device;
  final AppFailure? failure;
}
