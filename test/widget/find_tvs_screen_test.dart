import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/core/storage/saved_devices_store.dart';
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

final class _ControlledSource implements DiscoverySource {
  _ControlledSource(this._stream);

  final Stream<DiscoveredEndpoint> _stream;

  @override
  Stream<DiscoveredEndpoint> scan({required Duration timeout}) => _stream;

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

    expect(find.text('TVs'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.byIcon(CupertinoIcons.gear_alt), findsOneWidget);
    expect(find.byType(PullToRefreshBar), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Found TVs'), findsOneWidget);
    expect(find.text('XStream_Smart_Box_001'), findsOneWidget);
    expect(find.text('192.168.1.9'), findsOneWidget);
    expect(find.text('Add IP'), findsNothing);
  });

  testWidgets('FindTvsScreen shows empty state with Scan', (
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
      find.text('No TVs found nearby. Pull down to scan again.'),
      findsOneWidget,
    );
    expect(find.text('No TVs found yet'), findsOneWidget);
    expect(
      find.text('Make sure your phone and TV are\non the same Wi-Fi network.'),
      findsOneWidget,
    );
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('Supports Android TV & Google TV'), findsOneWidget);
    expect(find.text('Troubleshooting'), findsNothing);
    expect(find.text('Add TV by IP'), findsNothing);
  });

  testWidgets('FindTvsScreen shows scanning shimmer when device list is empty',
      (
    tester,
  ) async {
    final controller = StreamController<DiscoveredEndpoint>();
    final source = _ControlledSource(controller.stream);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(source),
          savedDevicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Scanning for devices...'), findsOneWidget);
    expect(
      find.text('Looking for TVs on your Wi-Fi network'),
      findsOneWidget,
    );

    await controller.close();
    await tester.pumpAndSettle();
  });

  testWidgets('FindTvsScreen shows scanning shimmer when device list is empty',
      (
    tester,
  ) async {
    final controller = StreamController<DiscoveredEndpoint>();
    final source = _ControlledSource(controller.stream);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(source),
          savedDevicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Scanning for devices...'), findsOneWidget);
    expect(
      find.text('Looking for TVs on your Wi-Fi network'),
      findsOneWidget,
    );

    await controller.close();
    await tester.pumpAndSettle();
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
    expect(
      find.text('No TVs found nearby. Pull down to scan again.'),
      findsNothing,
    );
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
    expect(find.text('TVs'), findsOneWidget);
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
    expect(find.text('Found TVs'), findsOneWidget);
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

  testWidgets('FindTvsScreen swipes left on saved TV to forget it', (
    tester,
  ) async {
    final fakeStore = _FakeSavedDevicesStore([
      const SavedDevice(
        id: 'saved-1',
        name: 'Bedroom TV',
        lastKnownHost: '192.168.1.44',
        protocolId: 'android_tv_remote_v2',
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(_EmptySource()),
          savedDevicesStoreProvider.overrideWithValue(fakeStore),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FindTvsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Bedroom TV'), findsOneWidget);

    await tester.drag(find.text('Bedroom TV'), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(fakeStore.forgottenIds, ['saved-1']);
    expect(find.text('Bedroom TV'), findsNothing);
  });

  testWidgets('FindTvsScreen switches between TVs and Settings tabs', (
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

    expect(find.text('TVs'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.byIcon(CupertinoIcons.gear_alt), findsOneWidget);

    await tester.tap(find.byIcon(CupertinoIcons.gear_alt));
    await tester.pumpAndSettle();

    expect(find.text('TVs'), findsNothing);
    expect(find.text('Add TV by IP'), findsOneWidget);
    expect(find.text('Troubleshooting'), findsOneWidget);
    expect(find.text('About & Privacy'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('TVs'));
    await tester.pumpAndSettle();

    expect(find.text('TVs'), findsOneWidget);
    expect(find.text('No TVs found yet'), findsOneWidget);
  });

  testWidgets('FindTvsScreen shows Paired TVs header for paired discovered TV',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wifiCheckProvider.overrideWithValue(() async => true),
          discoverySourceProvider.overrideWithValue(MockDiscoverySource()),
          protocolRegistryProvider.overrideWithValue(
            ProtocolRegistry([MockRemoteProtocol()]),
          ),
          savedDevicesProvider.overrideWith(
            (ref) async => const [
              SavedDevice(
                id: 'mock:192.168.1.9',
                name: 'XStream_Smart_Box_001',
                lastKnownHost: '192.168.1.9',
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

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Paired TVs'), findsOneWidget);
    expect(find.text('XStream_Smart_Box_001'), findsOneWidget);

    expect(find.text('1 device found on Wi-Fi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final crossFade = tester.widget<AnimatedCrossFade>(
      find.byType(AnimatedCrossFade),
    );
    expect(crossFade.crossFadeState, CrossFadeState.showSecond);
  });
}

final class _FakeSavedDevicesStore implements SavedDevicesStore {
  _FakeSavedDevicesStore(this.devices);

  final List<SavedDevice> devices;
  final List<String> forgottenIds = [];

  @override
  Future<void> forget(String deviceId) async {
    forgottenIds.add(deviceId);
    devices.removeWhere((d) => d.id == deviceId);
  }

  @override
  Future<List<SavedDevice>> loadAll() async => List.unmodifiable(devices);

  @override
  Future<void> save(SavedDevice device) async => devices.add(device);

  @override
  Future<void> updateAlias({required String deviceId, String? alias}) async {}
}
