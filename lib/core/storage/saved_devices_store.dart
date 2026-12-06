import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/devices/domain/device_models.dart';
import 'secure_credential_store.dart';

/// Persists non-secret saved device metadata in [SharedPreferences] and
/// coordinates credential removal with [SecureCredentialStore].
abstract interface class SavedDevicesStore {
  Future<List<SavedDevice>> loadAll();
  Future<void> save(SavedDevice device);
  Future<void> updateAlias({required String deviceId, String? alias});
  Future<void> forget(String deviceId);
}

final class SharedPrefsSavedDevicesStore implements SavedDevicesStore {
  SharedPrefsSavedDevicesStore({
    required SecureCredentialStore credentialStore,
    SharedPreferences? prefs,
  })  : _credentialStore = credentialStore,
        _prefs = prefs;

  static const _storageKey = 'remora_saved_devices_v1';

  final SecureCredentialStore _credentialStore;
  final SharedPreferences? _prefs;

  Future<SharedPreferences> get _preferences async =>
      _prefs ?? await SharedPreferences.getInstance();

  @override
  Future<List<SavedDevice>> loadAll() async {
    final prefs = await _preferences;
    final rawList = prefs.getStringList(_storageKey) ?? const [];
    final devices = <SavedDevice>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          devices.add(SavedDevice.fromJson(decoded));
        }
      } catch (_) {
        // Ignore malformed entries rather than crashing startup.
      }
    }
    return devices;
  }

  @override
  Future<void> save(SavedDevice device) async {
    final prefs = await _preferences;
    final current = await loadAll();
    final updated = [
      for (final existing in current)
        if (existing.id != device.id) existing,
      device,
    ];
    await prefs.setStringList(
      _storageKey,
      updated.map((d) => jsonEncode(d.toJson())).toList(),
    );
  }

  @override
  Future<void> updateAlias({required String deviceId, String? alias}) async {
    final prefs = await _preferences;
    final current = await loadAll();
    final normalized = alias?.trim();
    final updated = [
      for (final existing in current)
        if (existing.id == deviceId)
          SavedDevice(
            id: existing.id,
            name: existing.name,
            alias: (normalized != null && normalized.isNotEmpty)
                ? normalized
                : null,
            lastKnownHost: existing.lastKnownHost,
            port: existing.port,
            protocolId: existing.protocolId,
            capabilities: existing.capabilities,
          )
        else
          existing,
    ];
    await prefs.setStringList(
      _storageKey,
      updated.map((d) => jsonEncode(d.toJson())).toList(),
    );
  }

  @override
  Future<void> forget(String deviceId) async {
    final prefs = await _preferences;
    final current = await loadAll();
    final updated = current.where((d) => d.id != deviceId).toList();
    await prefs.setStringList(
      _storageKey,
      updated.map((d) => jsonEncode(d.toJson())).toList(),
    );
    await _credentialStore.deleteSecret(deviceId);
  }
}
