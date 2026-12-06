import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/app/providers.dart';
import 'package:remora/core/errors/app_failure.dart';
import 'package:remora/core/storage/secure_credential_store.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/features/remote/domain/remote_session_state.dart';
import 'package:remora/features/remote/presentation/services/connection_notification_service.dart';
import 'package:remora/protocols/protocol_registry.dart';
import 'package:remora/protocols/remote_protocol.dart';

final class _FakeCredentialStore implements SecureCredentialStore {
  @override
  Future<void> deleteSecret(String deviceId) async {}

  @override
  Future<String?> readSecret(String deviceId) async => 'secret';

  @override
  Future<void> saveSecret({
    required String deviceId,
    required String secret,
  }) async {}
}

final class _FakeSession implements RemoteSession {
  _FakeSession({
    this.supportedKeys = const {RemoteKey.ok, RemoteKey.back},
  });

  final Set<RemoteKey> supportedKeys;
  final sentKeys = <RemoteKey>[];
  final launchedApps = <String>[];
  final controller = StreamController<DeviceConnectionState>.broadcast();

  @override
  DeviceCapabilities get capabilities => DeviceCapabilities(
        supportedKeys: supportedKeys,
        supportedApps: const {RemoteAppIds.youtube},
      );

  @override
  Stream<DeviceConnectionState> get connectionState => controller.stream;

  @override
  Future<void> disconnect() async {
    await controller.close();
  }

  @override
  Future<void> launchApp(String appId) async => launchedApps.add(appId);

  @override
  Future<bool> startVoiceStream(Stream<Uint8List> pcm8kMonoStream) async =>
      true;

  @override
  Future<void> stopVoiceStream() async {}

  @override
  Future<void> sendKey(RemoteKey key) async => sentKeys.add(key);
}

final class _FakeProtocol implements RemoteProtocol {
  _FakeProtocol(this.session);

  final _FakeSession session;

  @override
  String get id => 'fake_protocol';

  @override
  String get displayName => 'Fake';

  @override
  bool supportsEndpoint(DiscoveredEndpoint endpoint) => true;

  @override
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint) async =>
      throw UnimplementedError();

  @override
  Future<PairingResult> pair(
          DeviceDescriptor device, PairingInput input) async =>
      throw UnimplementedError();

  @override
  Future<RemoteSession> connect(
    DeviceDescriptor device, {
    String? secretCredential,
  }) async =>
      session;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const device = DeviceDescriptor(
    id: 'fake:1',
    name: 'Test TV',
    host: '192.168.1.9',
    protocolId: 'fake_protocol',
    isProtocolSupported: true,
    isPaired: true,
  );

  test('RemoteController sends supported keys and flags unsupported keys',
      () async {
    final session = _FakeSession();
    final container = ProviderContainer(
      overrides: [
        wifiCheckProvider.overrideWithValue(() async => true),
        connectivityStreamProvider.overrideWithValue(const Stream.empty()),
        secureCredentialStoreProvider.overrideWithValue(_FakeCredentialStore()),
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([_FakeProtocol(session)]),
        ),
      ],
    );
    addTearDown(container.dispose);

    // Trigger build and await deterministic connect().
    final notifier = container.read(remoteSessionProvider(device).notifier);
    await notifier.connect();

    final state = container.read(remoteSessionProvider(device));
    expect(state, isA<RemoteConnected>());

    await notifier.sendKey(RemoteKey.ok);
    expect(session.sentKeys, [RemoteKey.ok]);

    await notifier.sendKey(RemoteKey.live);
    expect(session.sentKeys, [RemoteKey.ok]);
    final afterUnsupported =
        container.read(remoteSessionProvider(device)) as RemoteConnected;
    expect(afterUnsupported.lastCommandError, isA<CommandUnsupported>());

    await notifier.launchApp(RemoteAppIds.youtube);
    expect(session.launchedApps, [RemoteAppIds.youtube]);
  });

  test('RemoteController reconnects without premature RemoteDisconnected',
      () async {
    var connectAttempts = 0;
    final session = _FakeSession(
      supportedKeys: const {RemoteKey.volumeDown, RemoteKey.volumeUp},
    );

    final container = ProviderContainer(
      overrides: [
        wifiCheckProvider.overrideWithValue(() async => true),
        connectivityStreamProvider.overrideWithValue(const Stream.empty()),
        secureCredentialStoreProvider.overrideWithValue(_FakeCredentialStore()),
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([
            _FlakyProtocol(
              onConnect: () {
                connectAttempts++;
                if (connectAttempts == 2) {
                  throw const TransportDisconnected();
                }
                return session;
              },
            ),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    final states = <RemoteSessionState>[];
    container.listen(
      remoteSessionProvider(device),
      (_, next) => states.add(next),
      fireImmediately: true,
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(
        container.read(remoteSessionProvider(device)), isA<RemoteConnected>());

    // Simulate socket drop (attempt 2 fails, attempt 3 succeeds).
    session.controller.add(DeviceConnectionState.disconnected);
    await Future<void>.delayed(const Duration(seconds: 3));

    expect(
        container.read(remoteSessionProvider(device)), isA<RemoteConnected>());
    expect(states.whereType<RemoteDisconnected>(), isEmpty);
    expect(states.whereType<RemoteReconnecting>(), isNotEmpty);
  });

  test(
      'RemoteController shows connected notification and handles quick actions',
      () async {
    final session = _FakeSession(
      supportedKeys: const {RemoteKey.volumeDown, RemoteKey.volumeUp},
    );
    final notificationService = _FakeNotificationService();
    final container = ProviderContainer(
      overrides: [
        wifiCheckProvider.overrideWithValue(() async => true),
        connectivityStreamProvider.overrideWithValue(const Stream.empty()),
        secureCredentialStoreProvider.overrideWithValue(_FakeCredentialStore()),
        protocolRegistryProvider.overrideWithValue(
          ProtocolRegistry([_FakeProtocol(session)]),
        ),
        connectionNotificationServiceProvider
            .overrideWithValue(notificationService),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(remoteSessionProvider(device).notifier);
    await notifier.connect();

    expect(notificationService.shownDeviceNames, contains('Test TV'));

    await notificationService.trigger(RemoteNotificationAction.volumeDown);
    await notificationService.trigger(RemoteNotificationAction.volumeUp);
    expect(
      session.sentKeys,
      [RemoteKey.volumeDown, RemoteKey.volumeUp],
    );

    await notificationService.trigger(RemoteNotificationAction.disconnect);
    expect(
      container.read(remoteSessionProvider(device)),
      isA<RemoteDisconnected>(),
    );
    expect(notificationService.dismissCount, greaterThanOrEqualTo(1));
  });
}

final class _FakeNotificationService implements ConnectionNotificationService {
  final List<String> shownDeviceNames = [];
  int dismissCount = 0;
  Future<void> Function(RemoteNotificationAction action)? _handler;

  @override
  Future<void> dismiss() async {
    dismissCount += 1;
  }

  @override
  void setActionHandler(
    Future<void> Function(RemoteNotificationAction action)? handler,
  ) {
    _handler = handler;
  }

  @override
  Future<void> showConnected({required String deviceName}) async {
    shownDeviceNames.add(deviceName);
  }

  Future<void> trigger(RemoteNotificationAction action) async {
    await _handler?.call(action);
  }
}

final class _FlakyProtocol implements RemoteProtocol {
  _FlakyProtocol({required this.onConnect});

  final RemoteSession Function() onConnect;

  @override
  String get id => 'fake_protocol';

  @override
  String get displayName => 'Flaky';

  @override
  bool supportsEndpoint(DiscoveredEndpoint endpoint) => true;

  @override
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint) async =>
      throw UnimplementedError();

  @override
  Future<PairingResult> pair(
          DeviceDescriptor device, PairingInput input) async =>
      throw UnimplementedError();

  @override
  Future<RemoteSession> connect(
    DeviceDescriptor device, {
    String? secretCredential,
  }) async =>
      onConnect();
}
