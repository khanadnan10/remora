import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/saved_devices_store.dart';
import '../core/storage/secure_credential_store.dart';
import '../features/devices/domain/device_models.dart';
import '../features/discovery/data/discovery_repository_impl.dart';
import '../features/discovery/data/nsd_discovery_source.dart';
import '../features/discovery/domain/discovery_repository.dart';
import '../features/discovery/presentation/providers/discovery_controller.dart';
import '../features/pairing/domain/pairing_state.dart';
import '../features/pairing/presentation/providers/pairing_controller.dart';
import '../features/remote/domain/remote_session_state.dart';
import '../features/remote/presentation/providers/remote_controller.dart';
import '../features/remote/presentation/services/connection_notification_service.dart';
import '../protocols/adapters/android_tv_remote_v2/android_tv_remote_v2_protocol.dart';
import '../protocols/protocol_registry.dart';

final secureCredentialStoreProvider = Provider<SecureCredentialStore>(
  (ref) => FlutterSecureCredentialStore(),
);

final savedDevicesStoreProvider = Provider<SavedDevicesStore>(
  (ref) => SharedPrefsSavedDevicesStore(
    credentialStore: ref.watch(secureCredentialStoreProvider),
  ),
);

final savedDevicesProvider = FutureProvider<List<SavedDevice>>(
  (ref) => ref.watch(savedDevicesStoreProvider).loadAll(),
);

/// Registry of verified protocol adapters.
final protocolRegistryProvider = Provider<ProtocolRegistry>(
  (ref) => ProtocolRegistry([
    AndroidTvRemoteV2Protocol(),
  ]),
);

final discoverySourceProvider = Provider<DiscoverySource>(
  (ref) => NsdDiscoverySource(
    serviceTypes: const [
      AndroidTvRemoteV2Protocol.serviceType,
    ],
  ),
);

final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => DiscoveryRepositoryImpl(
    source: ref.watch(discoverySourceProvider),
    registry: ref.watch(protocolRegistryProvider),
  ),
);

final wifiCheckProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    final results = await Connectivity().checkConnectivity();
    if (results.isEmpty) return true;
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  },
);

final connectivityStreamProvider = Provider<Stream<List<ConnectivityResult>>>(
  (ref) => Connectivity().onConnectivityChanged,
);

final discoveryControllerProvider =
    AutoDisposeNotifierProvider<DiscoveryController, DiscoveryState>(
  DiscoveryController.new,
);

final pairingControllerProvider = AutoDisposeNotifierProviderFamily<
    PairingController, PairingState, DeviceDescriptor>(
  PairingController.new,
);

final remoteSessionProvider = AutoDisposeNotifierProviderFamily<
    RemoteController, RemoteSessionState, DeviceDescriptor>(
  RemoteController.new,
);

final connectionNotificationServiceProvider =
    Provider<ConnectionNotificationService>(
  (ref) => MethodChannelConnectionNotificationService(),
);
