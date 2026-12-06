import 'package:flutter_test/flutter_test.dart';
import 'package:remora/core/storage/saved_devices_store.dart';
import 'package:remora/core/storage/secure_credential_store.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _InMemoryCredentialStore implements SecureCredentialStore {
  final Map<String, String> _map = {};

  @override
  Future<void> deleteSecret(String deviceId) async => _map.remove(deviceId);

  @override
  Future<String?> readSecret(String deviceId) async => _map[deviceId];

  @override
  Future<void> saveSecret({
    required String deviceId,
    required String secret,
  }) async {
    _map[deviceId] = secret;
  }
}

void main() {
  test('SharedPrefsSavedDevicesStore saves, loads, and forgets device + secret',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final credStore = _InMemoryCredentialStore();
    final store = SharedPrefsSavedDevicesStore(
      credentialStore: credStore,
      prefs: prefs,
    );

    const device = SavedDevice(
      id: 'tv-1',
      name: 'XStream_Smart_Box_001',
      lastKnownHost: '192.168.1.9',
      port: 6466,
      protocolId: 'mock_tv_protocol',
      capabilities: DeviceCapabilities(
        supportedKeys: {RemoteKey.up, RemoteKey.ok},
      ),
    );

    await credStore.saveSecret(deviceId: device.id, secret: 'token-123');
    await store.save(device);

    final loaded = await store.loadAll();
    expect(loaded.length, 1);
    expect(loaded.first.id, 'tv-1');
    expect(loaded.first.displayName, 'XStream_Smart_Box_001');
    expect(loaded.first.capabilities.supportsKey(RemoteKey.ok), isTrue);

    await store.updateAlias(deviceId: 'tv-1', alias: 'Living Room TV');
    final renamed = await store.loadAll();
    expect(renamed.first.alias, 'Living Room TV');
    expect(renamed.first.displayName, 'Living Room TV');

    await store.forget('tv-1');
    expect(await store.loadAll(), isEmpty);
    expect(await credStore.readSecret('tv-1'), isNull);
  });
}
