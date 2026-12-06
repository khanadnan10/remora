import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/core/storage/saved_devices_store.dart';
import 'package:remora/core/storage/secure_credential_store.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/features/pairing/presentation/screens/pairing_screen.dart';
import 'package:remora/protocols/protocol_registry.dart';

final class _FakeCredentialStore implements SecureCredentialStore {
  final Map<String, String> _secrets = {};

  @override
  Future<void> deleteSecret(String deviceId) async => _secrets.remove(deviceId);

  @override
  Future<String?> readSecret(String deviceId) async => _secrets[deviceId];

  @override
  Future<void> saveSecret({
    required String deviceId,
    required String secret,
  }) async {
    _secrets[deviceId] = secret;
  }
}

final class _FakeSavedDevicesStore implements SavedDevicesStore {
  final List<SavedDevice> devices = [];

  @override
  Future<void> forget(String deviceId) async =>
      devices.removeWhere((d) => d.id == deviceId);

  @override
  Future<List<SavedDevice>> loadAll() async => devices;

  @override
  Future<void> save(SavedDevice device) async => devices.add(device);

  @override
  Future<void> updateAlias({required String deviceId, String? alias}) async {}
}

void main() {
  const testDevice = DeviceDescriptor(
    id: 'mock:192.168.1.9',
    name: 'XStream_Smart_Box_001',
    host: '192.168.1.9',
    port: 6466,
    protocolId: 'mock_tv_protocol',
    isProtocolSupported: true,
  );

  testWidgets('PairingScreen reveals PIN field when protocol requests PIN', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          protocolRegistryProvider.overrideWithValue(
            ProtocolRegistry([MockRemoteProtocol()]),
          ),
          secureCredentialStoreProvider
              .overrideWithValue(_FakeCredentialStore()),
          savedDevicesStoreProvider.overrideWithValue(_FakeSavedDevicesStore()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const PairingScreen(device: testDevice),
        ),
      ),
    );

    expect(find.text('Pair'), findsOneWidget);
    expect(find.text('Pairing code'), findsNothing);

    await tester.tap(find.text('Pair'));
    await tester.pumpAndSettle();

    expect(find.text('Pairing code'), findsOneWidget);
    expect(find.text('Submit code'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    final submitButtonShort = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Submit code'),
    );
    expect(submitButtonShort.onPressed, isNull);

    await tester.enterText(find.byType(TextField), '9999');
    await tester.pump();
    final submitButtonValid = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Submit code'),
    );
    expect(submitButtonValid.onPressed, isNotNull);

    await tester.tap(find.text('Submit code'));
    await tester.pumpAndSettle();

    expect(
      find.text('Pairing was rejected or the code was incorrect. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Pairing code'), findsOneWidget);
    expect(find.text('Submit code'), findsOneWidget);
  });
}
