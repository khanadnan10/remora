import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/discovery_repository.dart';

/// Coordinates local-network discovery and manual IP probing.
final class DiscoveryController extends AutoDisposeNotifier<DiscoveryState> {
  StreamSubscription<List<DeviceDescriptor>>? _scanSub;

  @override
  DiscoveryState build() {
    ref.onDispose(() {
      unawaited(_scanSub?.cancel());
    });
    unawaited(startScan());
    return const DiscoveryScanning();
  }

  Future<void> startScan() async {
    state = const DiscoveryScanning();
    final repository = ref.read(discoveryRepositoryProvider);
    final hasWifi = ref.read(wifiCheckProvider);
    await _scanSub?.cancel();
    _scanSub = null;

    try {
      if (!await hasWifi()) {
        state = const DiscoveryError(NoActiveNetwork());
        return;
      }
    } catch (_) {
      // Proceed if platform connectivity check is unavailable.
    }

    var latestDevices = <DeviceDescriptor>[];
    final completer = Completer<void>();

    _scanSub = repository.discoverDevices().listen(
      (devices) {
        latestDevices = devices;
        state = DiscoveryScanning(devices: devices);
      },
      onError: (Object error) {
        _scanSub = null;
        AppLogger.warn('Discovery', 'Scan error: $error');
        if (error is AppFailure) {
          state = DiscoveryError(error);
        } else {
          state = const DiscoveryError(DiscoveryTimeout());
        }
        if (!completer.isCompleted) completer.complete();
      },
      onDone: () {
        _scanSub = null;
        state = latestDevices.isEmpty
            ? const DiscoveryEmpty()
            : DiscoveryResults(latestDevices);
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );

    await completer.future;
  }

  Future<DeviceDescriptor> probeManualHost(String rawHost) {
    return ref.read(discoveryRepositoryProvider).probeManualHost(rawHost);
  }
}
