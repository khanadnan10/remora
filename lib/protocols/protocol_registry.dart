import '../features/devices/domain/device_models.dart';
import 'remote_protocol.dart';

/// Selects a verified [RemoteProtocol] adapter based on service discovery
/// metadata and protocol evidence — never solely from a device display name.
final class ProtocolRegistry {
  ProtocolRegistry(List<RemoteProtocol> protocols)
      : _protocols = List.unmodifiable(protocols);

  final List<RemoteProtocol> _protocols;

  RemoteProtocol? byId(String id) {
    for (final protocol in _protocols) {
      if (protocol.id == id) return protocol;
    }
    return null;
  }

  /// Identifies an endpoint using the first matching protocol adapter.
  ///
  /// If no adapter supports the endpoint, returns an unsupported
  /// [DeviceDescriptor] so the UI can communicate that limitation honestly.
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint) async {
    for (final protocol in _protocols) {
      if (protocol.supportsEndpoint(endpoint)) {
        return protocol.identify(endpoint);
      }
    }

    final fallbackName = (endpoint.displayName?.trim().isNotEmpty ?? false)
        ? endpoint.displayName!.trim()
        : endpoint.host;

    return DeviceDescriptor(
      id: 'unidentified:${endpoint.host}:${endpoint.port ?? 0}',
      name: fallbackName,
      host: endpoint.host,
      port: endpoint.port,
      isProtocolSupported: false,
    );
  }
}
