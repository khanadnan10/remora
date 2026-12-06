import 'dart:typed_data';

import '../features/devices/domain/device_models.dart';

/// Describes what user input a protocol requires during pairing.
enum PairingRequirement {
  none,
  pinDisplayedOnTv,
  confirmOnTv,
}

/// User-supplied pairing input (e.g., PIN shown on the TV screen).
final class PairingInput {
  const PairingInput({this.pin});

  final String? pin;
}

/// Outcome of a pairing handshake.
sealed class PairingResult {
  const PairingResult();
}

final class PairingSuccess extends PairingResult {
  const PairingSuccess({
    required this.device,
    this.secretCredential,
  });

  final DeviceDescriptor device;

  /// Optional token/certificate persisted in Android Keystore-backed storage.
  final String? secretCredential;
}

final class PairingNeedsInput extends PairingResult {
  const PairingNeedsInput(this.requirement);

  final PairingRequirement requirement;
}

/// Contract implemented by every verified Wi-Fi remote protocol adapter.
abstract interface class RemoteProtocol {
  String get id;
  String get displayName;

  /// Returns whether this adapter recognizes the discovered service metadata.
  bool supportsEndpoint(DiscoveredEndpoint endpoint);

  /// Identifies the device and its protocol compatibility without faking support.
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint);

  /// Starts or completes the pairing handshake supported by the device.
  Future<PairingResult> pair(DeviceDescriptor device, PairingInput input);

  /// Opens a control session using stored credentials if required.
  Future<RemoteSession> connect(
    DeviceDescriptor device, {
    String? secretCredential,
  });
}

/// Active control session to a paired device.
abstract interface class RemoteSession {
  DeviceCapabilities get capabilities;
  Stream<DeviceConnectionState> get connectionState;

  Future<void> sendKey(RemoteKey key);
  Future<void> launchApp(String appId);
  Future<bool> startVoiceStream(Stream<Uint8List> pcm8kMonoStream);
  Future<void> stopVoiceStream();
  Future<void> disconnect();
}
