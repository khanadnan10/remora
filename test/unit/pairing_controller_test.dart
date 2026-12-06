import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/core/errors/app_failure.dart';
import 'package:remora/core/storage/saved_devices_store.dart';
import 'package:remora/core/storage/secure_credential_store.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/features/pairing/domain/pairing_state.dart';
import 'package:remora/protocols/protocol_registry.dart';

final class _FakeCredentialStore implements SecureCredentialStore {
  final Map<String, String> secrets = {};

  @override
  Future<void> deleteSecret(String deviceId) async => secrets.remove(deviceId);

  @override
  Future<String?> readSecret(String deviceId) async => secrets[deviceId];

  @override
  Future<void> saveSecret({
    required String deviceId,
    required String secret,
  }) async {
    secrets[deviceId] = secret;
  }
}

final class _FakeSavedDevicesStore implements SavedDevicesStore {
  final List<SavedDevice> devices = [];

  @override
  Future<void> forget(String deviceId) async =>
      devices.removeWhere((d) => d.id == deviceId);

  @override
  Future<List<SavedDevice>> loadAll() async => List.unmodifiable(devices);

  @override
  Future<void> save(SavedDevice device) async {
    devices.removeWhere((d) => d.id == device.id);
    devices.add(device);
  }

  @override
  Future<void> updateAlias({required String deviceId, String? alias}) async {}
}

void main() {
  const supportedDevice = DeviceDescriptor(
    id: 'mock:192.168.1.9',
    name: 'XStream_Smart_Box_001',
    host: '192.168.1.9',
    port: 6466,
    protocolId: 'mock_tv_protocol',
    isProtocolSupported: true,
  );

  const unsupportedDevice = DeviceDescriptor(
    id: 'unidentified:192.168.1.50',
    name: 'Unknown TV',
    host: '192.168.1.50',
    isProtocolSupported: false,
  );

  test('PairingController transitions to PairingCompleted and persists secret',
      () async {
    final credStore = _FakeCredentialStore();
    final savedStore = _FakeSavedDevicesStore();

    final container = ProviderContainer(
      overrides: [
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([MockRemoteProtocol()]),
        ),
        secureCredentialStoreProvider.overrideWithValue(credStore),
        savedDevicesStoreProvider.overrideWithValue(savedStore),
      ],
    );
    addTearDown(container.dispose);

    final notifier =
        container.read(pairingControllerProvider(supportedDevice).notifier);

    expect(
      container.read(pairingControllerProvider(supportedDevice)),
      isA<PairingNotStarted>(),
    );

    await notifier.startPairing();
    expect(
      container.read(pairingControllerProvider(supportedDevice)),
      isA<PairingAwaitingInput>(),
    );

    await notifier.startPairing(pin: '0000');
    expect(
      container.read(pairingControllerProvider(supportedDevice)),
      isA<PairingCompleted>(),
    );
    expect(credStore.secrets[supportedDevice.id], 'mock_token_dev_only');
    expect(savedStore.devices.length, 1);
  });

  test('PairingController fails on invalid PIN without persisting credentials',
      () async {
    final credStore = _FakeCredentialStore();
    final savedStore = _FakeSavedDevicesStore();

    final container = ProviderContainer(
      overrides: [
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([MockRemoteProtocol()]),
        ),
        secureCredentialStoreProvider.overrideWithValue(credStore),
        savedDevicesStoreProvider.overrideWithValue(savedStore),
      ],
    );
    addTearDown(container.dispose);

    final notifier =
        container.read(pairingControllerProvider(supportedDevice).notifier);

    await notifier.startPairing(pin: '9999');

    final state = container.read(pairingControllerProvider(supportedDevice));
    expect(state, isA<PairingFailed>());
    expect(credStore.secrets, isEmpty);
    expect(savedStore.devices, isEmpty);
  });

  test('PairingController fails immediately for unsupported device', () async {
    final container = ProviderContainer(
      overrides: [
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([MockRemoteProtocol()]),
        ),
        secureCredentialStoreProvider.overrideWithValue(_FakeCredentialStore()),
        savedDevicesStoreProvider.overrideWithValue(_FakeSavedDevicesStore()),
      ],
    );
    addTearDown(container.dispose);

    final notifier =
        container.read(pairingControllerProvider(unsupportedDevice).notifier);
    await notifier.startPairing();

    final state = container.read(pairingControllerProvider(unsupportedDevice));
    expect(state, isA<PairingFailed>());
    expect((state as PairingFailed).failure, isA<UnsupportedProtocol>());
  });

  test('PairingController cancel transitions to PairingCancelled', () {
    final container = ProviderContainer(
      overrides: [
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([MockRemoteProtocol()]),
        ),
        secureCredentialStoreProvider.overrideWithValue(_FakeCredentialStore()),
        savedDevicesStoreProvider.overrideWithValue(_FakeSavedDevicesStore()),
      ],
    );
    addTearDown(container.dispose);

    container
        .read(pairingControllerProvider(supportedDevice).notifier)
        .cancel();

    expect(
      container.read(pairingControllerProvider(supportedDevice)),
      isA<PairingCancelled>(),
    );
  });
}
