import '../../../core/errors/app_failure.dart';
import '../../devices/domain/device_models.dart';

/// Explicit state for the Find TVs discovery flow.
sealed class DiscoveryState {
  const DiscoveryState();
}

final class DiscoveryScanning extends DiscoveryState {
  const DiscoveryScanning({this.devices = const []});

  final List<DeviceDescriptor> devices;
}

final class DiscoveryResults extends DiscoveryState {
  const DiscoveryResults(this.devices);

  final List<DeviceDescriptor> devices;
}

final class DiscoveryEmpty extends DiscoveryState {
  const DiscoveryEmpty();
}

final class DiscoveryError extends DiscoveryState {
  const DiscoveryError(this.failure);

  final AppFailure failure;
}

/// Source of raw local-network endpoints (e.g., NSD/mDNS or dev mock).
abstract interface class DiscoverySource {
  Stream<DiscoveredEndpoint> scan({required Duration timeout});
  Future<DiscoveredEndpoint?> probeHost(String host);
}

/// Coordinates endpoint discovery, deduplication, and protocol identification.
abstract interface class DiscoveryRepository {
  Stream<List<DeviceDescriptor>> discoverDevices({
    Duration timeout = const Duration(seconds: 5),
  });

  Future<DeviceDescriptor> probeManualHost(String rawHost);
}
