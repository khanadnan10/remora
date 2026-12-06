import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/app/theme/app_theme.dart';
import 'package:remora/core/storage/secure_credential_store.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/discovery/data/mock_discovery_source.dart';
import 'package:remora/features/remote/presentation/screens/remote_screen.dart';
import 'package:remora/protocols/protocol_registry.dart';

final class _FakeCredentialStore implements SecureCredentialStore {
  @override
  Future<void> deleteSecret(String deviceId) async {}

  @override
  Future<String?> readSecret(String deviceId) async => 'mock_token';

  @override
  Future<void> saveSecret({
    required String deviceId,
    required String secret,
  }) async {}
}

void main() {
  const testDevice = DeviceDescriptor(
    id: 'mock:192.168.1.9',
    name: 'XStream_Smart_Box_001',
    host: '192.168.1.9',
    port: 6466,
    protocolId: 'mock_tv_protocol',
    isProtocolSupported: true,
    isPaired: true,
    capabilities: DeviceCapabilities(
      supportedKeys: {
        RemoteKey.up,
        RemoteKey.down,
        RemoteKey.left,
        RemoteKey.right,
        RemoteKey.ok,
        RemoteKey.back,
        RemoteKey.home,
      },
    ),
  );

  testWidgets('RemoteScreen renders controls and gates unsupported buttons', (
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
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const RemoteScreen(device: testDevice),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Remote'), findsOneWidget);
    expect(find.text('XStream_Smart_Box_001 • Connected'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('NETFLIX'), findsOneWidget);

    // Supported button (OK) has enabled semantics; unsupported (live) is disabled.
    final okSemantics = tester.getSemantics(find.text('OK'));
    expect(okSemantics.hasFlag(SemanticsFlag.isEnabled), isTrue);

    final liveSemantics = tester.getSemantics(find.text('live'));
    expect(liveSemantics.hasFlag(SemanticsFlag.isEnabled), isFalse);
  });

  testWidgets('RemoteScreen returns to Find TVs when disconnected', (
    tester,
  ) async {
    const unsupportedDevice = DeviceDescriptor(
      id: 'unsupported:1',
      name: 'Broken TV',
      host: '192.168.1.99',
      isProtocolSupported: false,
    );

    final router = GoRouter(
      initialLocation: '/remote',
      routes: [
        GoRoute(
          path: '/find-tvs',
          builder: (_, __) => const Scaffold(body: Text('Find TVs Home')),
        ),
        GoRoute(
          path: '/remote',
          builder: (_, __) => const RemoteScreen(device: unsupportedDevice),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureCredentialStoreProvider
              .overrideWithValue(_FakeCredentialStore()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.dark(),
          routerConfig: router,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Find TVs Home'), findsOneWidget);
  });

  testWidgets(
      'RemoteScreen back press returns to Find TVs after pushReplacement', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/find-tvs',
      routes: [
        GoRoute(
          path: '/find-tvs',
          builder: (_, __) => const Scaffold(body: Text('Find TVs Home')),
        ),
        GoRoute(
          path: '/pairing',
          builder: (context, _) => Scaffold(
            body: ElevatedButton(
              onPressed: () =>
                  context.pushReplacement('/remote', extra: testDevice),
              child: const Text('Complete Pair'),
            ),
          ),
        ),
        GoRoute(
          path: '/remote',
          builder: (_, __) => const RemoteScreen(device: testDevice),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          protocolRegistryProvider.overrideWithValue(
            ProtocolRegistry([MockRemoteProtocol()]),
          ),
          secureCredentialStoreProvider
              .overrideWithValue(_FakeCredentialStore()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.dark(),
          routerConfig: router,
        ),
      ),
    );

    await tester.pumpAndSettle();
    router.push('/pairing');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Complete Pair'));
    await tester.pumpAndSettle();

    expect(find.text('Remote'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Find TVs Home'), findsOneWidget);
  });
}
