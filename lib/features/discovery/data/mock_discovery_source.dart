import 'dart:async';
import 'dart:typed_data';

import '../../../protocols/remote_protocol.dart';
import '../../devices/domain/device_models.dart';
import '../domain/discovery_repository.dart';

/// Development/test-only mock discovery source and protocol adapter.
///
/// Clearly isolated from production protocol adapters. Replace with a verified
/// NSD/mDNS source and protocol adapter only after Phase 0 completes.
final class MockDiscoverySource implements DiscoverySource {
  @override
  Stream<DiscoveredEndpoint> scan({required Duration timeout}) async* {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    yield const DiscoveredEndpoint(
      host: '192.168.1.9',
      port: 6466,
      displayName: 'XStream_Smart_Box_001',
      serviceType: '_mock-androidtv._tcp',
    );
  }

  @override
  Future<DiscoveredEndpoint?> probeHost(String host) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return DiscoveredEndpoint(
      host: host,
      port: 6466,
      displayName: 'Manual TV ($host)',
      serviceType: '_mock-androidtv._tcp',
      isManual: true,
    );
  }
}

/// Mock protocol adapter used strictly for Phase 1 UI & widget tests.
final class MockRemoteProtocol implements RemoteProtocol {
  @override
  String get id => 'mock_tv_protocol';

  @override
  String get displayName => 'Mock TV Protocol (UI Dev Only)';

  @override
  bool supportsEndpoint(DiscoveredEndpoint endpoint) =>
      endpoint.serviceType == '_mock-androidtv._tcp';

  @override
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint) async {
    return DeviceDescriptor(
      id: 'mock:${endpoint.host}',
      name: endpoint.displayName ?? endpoint.host,
      host: endpoint.host,
      port: endpoint.port,
      protocolId: id,
      isProtocolSupported: true,
      capabilities: const DeviceCapabilities(
        supportedKeys: {
          RemoteKey.up,
          RemoteKey.down,
          RemoteKey.left,
          RemoteKey.right,
          RemoteKey.ok,
          RemoteKey.back,
          RemoteKey.home,
          RemoteKey.menu,
          RemoteKey.volumeUp,
          RemoteKey.volumeDown,
          RemoteKey.mute,
          RemoteKey.power,
        },
      ),
    );
  }

  @override
  Future<PairingResult> pair(
    DeviceDescriptor device,
    PairingInput input,
  ) async {
    if (input.pin == null || input.pin!.isEmpty) {
      return const PairingNeedsInput(PairingRequirement.pinDisplayedOnTv);
    }
    if (input.pin == '0000') {
      return PairingSuccess(
        device: device.copyWith(isPaired: true),
        secretCredential: 'mock_token_dev_only',
      );
    }
    throw Exception('Invalid PIN (use 0000 in UI dev mode)');
  }

  @override
  Future<RemoteSession> connect(
    DeviceDescriptor device, {
    String? secretCredential,
  }) async {
    return _MockRemoteSession(device.capabilities);
  }
}

final class _MockRemoteSession implements RemoteSession {
  _MockRemoteSession(this.capabilities);

  @override
  final DeviceCapabilities capabilities;

  final _stateController = StreamController<DeviceConnectionState>.broadcast();

  @override
  Stream<DeviceConnectionState> get connectionState => _stateController.stream;

  @override
  Future<void> sendKey(RemoteKey key) async {}

  @override
  Future<void> launchApp(String appId) async {}

  @override
  Future<bool> startVoiceStream(Stream<Uint8List> pcm8kMonoStream) async =>
      true;

  @override
  Future<void> stopVoiceStream() async {}

  @override
  Future<void> disconnect() async {
    _stateController.add(DeviceConnectionState.disconnected);
    await _stateController.close();
  }
}
