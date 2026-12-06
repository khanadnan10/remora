import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/features/discovery/presentation/widgets/add_ip_sheet.dart';
import 'package:remora/protocols/protocol_registry.dart';

void main() {
  testWidgets(
      'AddIpSheet validates local IPv4 and returns descriptor on valid host', (
    tester,
  ) async {
    DeviceDescriptor? result;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(MockDiscoverySource()),
          protocolRegistryProvider.overrideWithValue(
            ProtocolRegistry([MockRemoteProtocol()]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<DeviceDescriptor>(
                    context: context,
                    builder: (_) => const AddIpSheet(),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Rejects public IPv4.
    await tester.enterText(find.byType(TextFormField), '8.8.8.8');
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid private IPv4 address or .local host'),
      findsOneWidget,
    );
    expect(result, isNull);

    // Accepts private IPv4 and pops with descriptor.
    await tester.enterText(find.byType(TextFormField), '192.168.1.50');
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.host, '192.168.1.50');
  });
}
