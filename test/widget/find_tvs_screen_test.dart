import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/features/discovery/domain/discovery_repository.dart';
import 'package:remora/features/discovery/presentation/screens/find_tvs_screen.dart';
import 'package:remora/features/discovery/presentation/widgets/pull_to_refresh_bar.dart';
import 'package:remora/protocols/protocol_registry.dart';

final class _EmptySource implements DiscoverySource {
  @override
  Stream<DiscoveredEndpoint> scan({required Duration timeout}) =>
      const Stream.empty();

  @override
  Future<DiscoveredEndpoint?> probeHost(String host) async => null;
}

void main() {
  testWidgets('FindTvsScreen shows discovered device and Add IP action', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(MockDiscoverySource()),
          protocolRegistryProvider.overrideWithValue(
            ProtocolRegistry([MockRemoteProtocol()]),
          ),
          savedDevicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    expect(find.byTooltip('More options'), findsOneWidget);
    expect(find.byType(PullToRefreshBar), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('XStream_Smart_Box_001'), findsOneWidget);
    expect(find.text('192.168.1.9'), findsOneWidget);
    expect(find.text('Add IP'), findsNothing);
  });

  testWidgets('FindTvsScreen shows empty state with Retry scan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(_EmptySource()),
          savedDevicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      find.text('No compatible TVs found on this Wi-Fi network.'),
      findsOneWidget,
    );
    expect(find.text('Retry scan'), findsOneWidget);
  });

  testWidgets('FindTvsScreen shows Saved TVs for quick reconnect', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(_EmptySource()),
          savedDevicesProvider.overrideWith(
            (ref) async => const [
              SavedDevice(
                id: 'saved-1',
                name: 'Bedroom TV',
                lastKnownHost: '192.168.1.44',
                protocolId: 'mock_tv_protocol',
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Saved TVs'), findsOneWidget);
    expect(find.text('Bedroom TV'), findsOneWidget);
    expect(find.text('192.168.1.44 • Paired'), findsOneWidget);
  });

  testWidgets('FindTvsScreen shows exit confirmation dialog on back press', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(_EmptySource()),
          savedDevicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
    await widgetsAppState.didPopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Exit Remora?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Exit'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Exit Remora?'), findsNothing);
    expect(find.byTooltip('More options'), findsOneWidget);
  });

  testWidgets('FindTvsScreen supports pull-to-refresh', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(MockDiscoverySource()),
          protocolRegistryProvider.overrideWithValue(
            ProtocolRegistry([MockRemoteProtocol()]),
          ),
          savedDevicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pump();
    expect(find.byType(PullToRefreshBar), findsOneWidget);

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('1 device found on Wi-Fi'), findsOneWidget);
    expect(find.text('XStream_Smart_Box_001'), findsOneWidget);
  });

  testWidgets('FindTvsScreen opens nickname sheet on long-press of paired TV', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(_EmptySource()),
          savedDevicesProvider.overrideWith(
            (ref) async => const [
              SavedDevice(
                id: 'saved-1',
                name: 'XStream_Smart_Box_001',
                lastKnownHost: '192.168.1.9',
                protocolId: 'android_tv_remote_v2',
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.longPress(find.text('XStream_Smart_Box_001'));
    await tester.pumpAndSettle();

    expect(find.text('Set device nickname'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Living Room TV');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Set device nickname'), findsNothing);
  });
}
