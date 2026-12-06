import 'package:flutter_test/flutter_test.dart';
import 'package:remora/core/errors/app_failure.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/discovery_repository_impl.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/features/discovery/domain/discovery_repository.dart';
import 'package:remora/protocols/protocol_registry.dart';

final class _DuplicateSource implements DiscoverySource {
  @override
  Stream<DiscoveredEndpoint> scan({required Duration timeout}) async* {
    yield const DiscoveredEndpoint(
      host: '192.168.1.20',
      port: 6466,
      displayName: 'Living Room TV',
      serviceType: '_mock-androidtv._tcp',
    );
    yield const DiscoveredEndpoint(
      host: '192.168.1.20',
      port: 6466,
      displayName: 'Living Room TV',
      serviceType: '_mock-androidtv._tcp',
    );
    yield const DiscoveredEndpoint(
      host: '192.168.1.30',
      port: 9999,
      displayName: 'Unknown Speaker',
      serviceType: '_unknown._tcp',
    );
  }

  @override
  Future<DiscoveredEndpoint?> probeHost(String host) async => null;
}

void main() {
  group('DiscoveryRepositoryImpl', () {
    test('deduplicates endpoints by stable device id and marks unsupported',
        () async {
      final repo = DiscoveryRepositoryImpl(
        source: _DuplicateSource(),
        registry: ProtocolRegistry([MockRemoteProtocol()]),
      );

      final emissions = await repo.discoverDevices().toList();
      final last = emissions.last;

      expect(last.length, 2);
      expect(last[0].isProtocolSupported, isTrue);
      expect(last[1].isProtocolSupported, isFalse);
    });

    test('rejects public IP in probeManualHost', () async {
      final repo = DiscoveryRepositoryImpl(
        source: _DuplicateSource(),
        registry: ProtocolRegistry([MockRemoteProtocol()]),
      );

      expect(
        () => repo.probeManualHost('8.8.8.8'),
        throwsA(isA<InvalidHostInput>()),
      );
    });
  });
}
