import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../protocols/remote_protocol.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/pairing_state.dart';

/// Manages the pairing state machine for a single [DeviceDescriptor].
final class PairingController
    extends AutoDisposeFamilyNotifier<PairingState, DeviceDescriptor> {
  bool _cancelled = false;

  @override
  PairingState build(DeviceDescriptor arg) {
    return PairingNotStarted(arg);
  }

  Future<void> startPairing({String? pin}) async {
    final device = arg;
    final registry = ref.read(protocolRegistryProvider);
    final credentialStore = ref.read(secureCredentialStoreProvider);
    final savedDevicesStore = ref.read(savedDevicesStoreProvider);

    final protocolId = device.protocolId;
    final protocol = protocolId == null ? null : registry.byId(protocolId);

    if (!device.isProtocolSupported || protocol == null) {
      state = PairingFailed(
        device: device,
        failure: const UnsupportedProtocol(),
      );
      return;
    }

    _cancelled = false;
    state = PairingInProgress(device);

    try {
      final result = await protocol.pair(device, PairingInput(pin: pin));
      if (_cancelled) {
        state = PairingCancelled(device);
        return;
      }

      switch (result) {
        case PairingNeedsInput(:final requirement):
          state =
              PairingAwaitingInput(device: device, requirement: requirement);
        case PairingSuccess(:final device, :final secretCredential):
          if (secretCredential != null && secretCredential.isNotEmpty) {
            await credentialStore.saveSecret(
              deviceId: device.id,
              secret: secretCredential,
            );
          }
          await savedDevicesStore.save(
            SavedDevice(
              id: device.id,
              name: device.name,
              alias: device.alias,
              lastKnownHost: device.host,
              port: device.port,
              protocolId: protocol.id,
              capabilities: device.capabilities,
            ),
          );
          ref.invalidate(savedDevicesProvider);
          AppLogger.info('Pairing', 'Paired device id=${device.id}');
          state = PairingCompleted(device);
      }
    } on AppFailure catch (failure) {
      AppLogger.warn(
        'Pairing',
        'Pairing failed id=${device.id}: ${failure.runtimeType}',
      );
      state = PairingFailed(device: device, failure: failure);
    } catch (error) {
      AppLogger.error('Pairing', 'Pairing error id=${device.id}', error);
      state = PairingFailed(
        device: device,
        failure: const PairingRejected(),
      );
    }
  }

  void cancel() {
    _cancelled = true;
    state = PairingCancelled(arg);
  }
}
