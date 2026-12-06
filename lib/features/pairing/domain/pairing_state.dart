import '../../../core/errors/app_failure.dart';
import '../../../protocols/remote_protocol.dart';
import '../../devices/domain/device_models.dart';

/// Explicit state machine for device pairing.
sealed class PairingState {
  const PairingState();
}

final class PairingNotStarted extends PairingState {
  const PairingNotStarted(this.device);

  final DeviceDescriptor device;
}

final class PairingAwaitingInput extends PairingState {
  const PairingAwaitingInput({
    required this.device,
    required this.requirement,
  });

  final DeviceDescriptor device;
  final PairingRequirement requirement;
}

final class PairingInProgress extends PairingState {
  const PairingInProgress(this.device);

  final DeviceDescriptor device;
}

final class PairingCompleted extends PairingState {
  const PairingCompleted(this.device);

  final DeviceDescriptor device;
}

final class PairingFailed extends PairingState {
  const PairingFailed({
    required this.device,
    required this.failure,
  });

  final DeviceDescriptor device;
  final AppFailure failure;
}

final class PairingCancelled extends PairingState {
  const PairingCancelled(this.device);

  final DeviceDescriptor device;
}
