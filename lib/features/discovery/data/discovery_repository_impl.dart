import 'dart:async';

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/host_validator.dart';
import '../../../protocols/protocol_registry.dart';
import '../../devices/domain/device_models.dart';
import '../domain/discovery_repository.dart';

final class DiscoveryRepositoryImpl implements DiscoveryRepository {
  DiscoveryRepositoryImpl({
    required DiscoverySource source,
    required ProtocolRegistry registry,
  })  : _source = source,
        _registry = registry;

  final DiscoverySource _source;
  final ProtocolRegistry _registry;

  @override
  Stream<List<DeviceDescriptor>> discoverDevices({
    Duration timeout = const Duration(seconds: 5),
  }) async* {
    final byId = <String, DeviceDescriptor>{};

    await for (final endpoint in _source.scan(timeout: timeout)) {
      final descriptor = await _registry.identify(endpoint);
      byId[descriptor.id] = descriptor;
      AppLogger.info('Discovery', 'Identified device id=${descriptor.id}');
      yield List<DeviceDescriptor>.unmodifiable(byId.values);
    }
  }

  @override
  Future<DeviceDescriptor> probeManualHost(String rawHost) async {
    final normalized = HostValidator.normalizeLocalHost(rawHost);
    if (normalized == null) {
      throw const InvalidHostInput();
    }

    final endpoint = await _source.probeHost(normalized);
    if (endpoint == null) {
      throw DeviceNotFound(diagnosticDetail: 'No response from $normalized');
    }

    return _registry.identify(endpoint);
  }
}
