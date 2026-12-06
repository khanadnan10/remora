import 'package:flutter_test/flutter_test.dart';
import 'package:remora/core/logging/app_logger.dart';

void main() {
  test('AppLogger.redact masks sensitive pairing secrets', () {
    const raw = 'pair pin=1234 token=abc-xyz secret=mysecret host=192.168.1.9';
    final redacted = AppLogger.redact(raw);

    expect(redacted, isNot(contains('1234')));
    expect(redacted, isNot(contains('abc-xyz')));
    expect(redacted, isNot(contains('mysecret')));
    expect(redacted, contains('pin=[REDACTED]'));
    expect(redacted, contains('token=[REDACTED]'));
    expect(redacted, contains('secret=[REDACTED]'));
    expect(redacted, contains('host=192.168.1.9'));
  });
}
