import 'package:flutter_test/flutter_test.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/protocols/protocol_registry.dart';

void main() {
  group('ProtocolRegistry', () {
    test('selects matching protocol by service metadata', () async {
      final registry = ProtocolRegistry([MockRemoteProtocol()]);

      final descriptor = await registry.identify(
        const DiscoveredEndpoint(
          host: '192.168.1.9',
          port: 6466,
          displayName: 'XStream_Smart_Box_001',
          serviceType: '_mock-androidtv._tcp',
        ),
      );

      expect(descriptor.isProtocolSupported, isTrue);
      expect(descriptor.protocolId, 'mock_tv_protocol');
    });

    test('returns unsupported descriptor when no adapter matches', () async {
      final registry = ProtocolRegistry([MockRemoteProtocol()]);

      final descriptor = await registry.identify(
        const DiscoveredEndpoint(
          host: '192.168.1.40',
          port: 8008,
          displayName: 'XStream_Smart_Box_001',
          serviceType: '_unknown._tcp',
        ),
      );

      expect(descriptor.isProtocolSupported, isFalse);
      expect(descriptor.protocolId, isNull);
    });
  });
}
