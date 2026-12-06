import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:nsd/nsd.dart' as nsd;

import '../../../core/logging/app_logger.dart';
import '../../../protocols/adapters/android_tv_remote_v2/android_tv_remote_v2_protocol.dart';
import '../../devices/domain/device_models.dart';
import '../domain/discovery_repository.dart';

/// Real local-network mDNS/NSD discovery source using Android NSD.
///
/// Only discovers service types explicitly registered by verified protocol
/// adapters; never scans arbitrary ports or public IP ranges.
final class NsdDiscoverySource implements DiscoverySource {
  NsdDiscoverySource({required List<String> serviceTypes})
      : _serviceTypes = List.unmodifiable(serviceTypes);

  final List<String> _serviceTypes;
  Future<void> _pendingStop = Future<void>.value();

  @override
  Stream<DiscoveredEndpoint> scan({required Duration timeout}) {
    if (_serviceTypes.isEmpty) {
      return const Stream.empty();
    }

    final controller = StreamController<DiscoveredEndpoint>();
    final discoveries = <nsd.Discovery>[];
    Timer? timer;
    var stopping = false;

    Future<void> stopAll() {
      if (stopping) return _pendingStop;
      stopping = true;
      timer?.cancel();
      if (!controller.isClosed) {
        unawaited(controller.close());
      }
      final stopFuture = _pendingStop.then((_) async {
        for (final discovery in discoveries) {
          try {
            await nsd
                .stopDiscovery(discovery)
                .timeout(const Duration(seconds: 2));
          } catch (_) {
            // Best-effort cleanup.
          }
        }
        discoveries.clear();
      });
      _pendingStop = stopFuture.catchError((_) {});
      return stopFuture;
    }

    controller.onListen = () async {
      try {
        await _pendingStop.timeout(const Duration(seconds: 2));
      } catch (_) {}
      if (controller.isClosed || stopping) return;

      // Required because `_androidtvremote2._tcp` exceeds RFC 6763's 15-char
      // service name limit enforced by nsd's default validator.
      nsd.disableServiceTypeValidation(true);

      timer = Timer(timeout, () {
        unawaited(stopAll());
      });

      for (final serviceType in _serviceTypes) {
        if (controller.isClosed || stopping) break;
        try {
          final discovery = await nsd
              .startDiscovery(
                serviceType,
                ipLookupType: nsd.IpLookupType.v4,
              )
              .timeout(const Duration(seconds: 4));
          if (controller.isClosed || stopping) {
            unawaited(
              nsd
                  .stopDiscovery(discovery)
                  .timeout(const Duration(seconds: 2))
                  .catchError((_) {}),
            );
            break;
          }
          discoveries.add(discovery);

          discovery.addServiceListener((service, status) {
            if (status != nsd.ServiceStatus.found || controller.isClosed) {
              return;
            }
            final host =
                service.host ?? service.addresses?.firstOrNull?.address;
            if (host == null || host.isEmpty) return;

            final txt = <String, String>{};
            final rawTxt = service.txt;
            if (rawTxt != null) {
              for (final entry in rawTxt.entries) {
                final bytes = entry.value;
                if (bytes != null) {
                  txt[entry.key] = utf8.decode(bytes, allowMalformed: true);
                }
              }
            }

            controller.add(
              DiscoveredEndpoint(
                host: host,
                port: service.port,
                displayName: service.name,
                serviceType: service.type ?? serviceType,
                txtRecords: txt,
              ),
            );
          });
        } catch (error) {
          AppLogger.warn(
              'NsdDiscovery', 'Failed to start $serviceType: $error');
        }
      }

      if (discoveries.isEmpty) {
        await stopAll();
      }
    };

    controller.onCancel = stopAll;
    return controller.stream;
  }

  @override
  Future<DiscoveredEndpoint?> probeHost(String host) async {
    try {
      final socket = await Socket.connect(
        host,
        AndroidTvRemoteV2Protocol.pairingPort,
        timeout: const Duration(seconds: 2),
      );
      await socket.close();
      return DiscoveredEndpoint(
        host: host,
        port: AndroidTvRemoteV2Protocol.remotePort,
        displayName: host,
        serviceType: AndroidTvRemoteV2Protocol.serviceType,
        isManual: true,
      );
    } on SocketException {
      return null;
    }
  }
}
