import 'package:flutter_test/flutter_test.dart';
import 'package:remora/core/network/host_validator.dart';

void main() {
  group('HostValidator.normalizeLocalHost', () {
    test('accepts private IPv4 addresses', () {
      expect(HostValidator.normalizeLocalHost('192.168.1.9'), '192.168.1.9');
      expect(HostValidator.normalizeLocalHost(' 10.0.0.42 '), '10.0.0.42');
      expect(HostValidator.normalizeLocalHost('172.16.5.1'), '172.16.5.1');
      expect(HostValidator.normalizeLocalHost('172.31.255.2'), '172.31.255.2');
      expect(HostValidator.normalizeLocalHost('169.254.1.2'), '169.254.1.2');
    });

    test('accepts .local mDNS hostnames', () {
      expect(
        HostValidator.normalizeLocalHost('living-room-tv.local'),
        'living-room-tv.local',
      );
    });

    test('rejects public IPs, empty strings, and invalid hosts', () {
      expect(HostValidator.normalizeLocalHost(''), isNull);
      expect(HostValidator.normalizeLocalHost('8.8.8.8'), isNull);
      expect(HostValidator.normalizeLocalHost('172.32.0.1'), isNull);
      expect(HostValidator.normalizeLocalHost('example.com'), isNull);
      expect(HostValidator.normalizeLocalHost('not an ip'), isNull);
    });
  });
}
