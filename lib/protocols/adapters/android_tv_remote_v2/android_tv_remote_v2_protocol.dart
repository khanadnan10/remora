import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../features/devices/domain/device_models.dart';
import '../../remote_protocol.dart';
import 'android_tv_keycodes.dart';
import 'android_tv_messages.dart';
import 'pairing_crypto.dart';
import 'proto_wire.dart';

/// Protocol adapter for Android TV Remote Protocol v2 (`_androidtvremote2._tcp`).
final class AndroidTvRemoteV2Protocol implements RemoteProtocol {
  static const String serviceType = '_androidtvremote2._tcp';
  static const int pairingPort = 6467;
  static const int remotePort = 6466;
  static const Duration _ioTimeout = Duration(seconds: 8);

  final Map<String, _PendingPairingSession> _pendingPairings = {};

  @override
  String get id => 'android_tv_remote_v2';

  @override
  String get displayName => 'Android TV Remote v2';

  @override
  bool supportsEndpoint(DiscoveredEndpoint endpoint) {
    final type = endpoint.serviceType ?? '';
    if (type.contains('_androidtvremote2')) return true;
    return endpoint.isManual;
  }

  @override
  Future<DeviceDescriptor> identify(DiscoveredEndpoint endpoint) async {
    final name = (endpoint.displayName?.trim().isNotEmpty ?? false)
        ? endpoint.displayName!.trim()
        : endpoint.host;

    return DeviceDescriptor(
      id: 'atv2:${endpoint.host}',
      name: name,
      host: endpoint.host,
      port: endpoint.port ?? remotePort,
      protocolId: id,
      isProtocolSupported: true,
      capabilities: AndroidTvKeycodes.defaultCapabilities(),
    );
  }

  @override
  Future<PairingResult> pair(
    DeviceDescriptor device,
    PairingInput input,
  ) async {
    final pin = input.pin?.trim();
    if (pin == null || pin.isEmpty) {
      await _disposePendingPairing(device.id);

      final identity = PairingCrypto.generateClientIdentity();
      final context = SecurityContext()
        ..useCertificateChainBytes(utf8.encode(identity.certificatePem))
        ..usePrivateKeyBytes(utf8.encode(identity.privateKeyPem));

      X509Certificate? serverCert;
      final socket = await _connectTls(
        host: device.host,
        port: pairingPort,
        context: context,
        onBadCertificate: (cert) {
          serverCert = cert;
          return true; // Trust-on-first-use during pairing; pinned on success.
        },
      );

      final reader = _FramedProtoReader(socket);
      try {
        _sendFramed(
          socket,
          AndroidTvMessages.pairingRequest(
            serviceName: 'remora',
            clientName: 'Remora',
          ),
        );
        await _readExpectingField(reader, 11); // pairing_request_ack

        _sendFramed(socket, AndroidTvMessages.pairingOption());
        await _readExpectingField(reader, 20); // pairing_option

        _sendFramed(socket, AndroidTvMessages.pairingConfiguration());
        await _readExpectingField(reader, 31); // pairing_configuration_ack

        if (serverCert == null) {
          throw const PairingRejected(
            diagnosticDetail: 'TV did not present an X.509 certificate.',
          );
        }

        _pendingPairings[device.id] = _PendingPairingSession(
          socket: socket,
          reader: reader,
          identity: identity,
          serverCertDer: Uint8List.fromList(serverCert!.der),
        );

        return const PairingNeedsInput(PairingRequirement.pinDisplayedOnTv);
      } catch (error) {
        await reader.dispose();
        await socket.close();
        if (error is AppFailure) rethrow;
        throw PairingTimeout(diagnosticDetail: error.toString());
      }
    }

    final pending = _pendingPairings.remove(device.id);
    if (pending == null) {
      throw const PairingTimeout(
        diagnosticDetail: 'Pairing session expired; start pairing again.',
      );
    }

    try {
      final serverRsa = PairingCrypto.extractRsaFromDer(pending.serverCertDer);
      final secretBytes = PairingCrypto.computePairingSecret(
        clientModulus: pending.identity.modulus,
        clientExponent: pending.identity.exponent,
        serverModulus: serverRsa.modulus,
        serverExponent: serverRsa.exponent,
        pin: pin,
      );

      _sendFramed(pending.socket, AndroidTvMessages.pairingSecret(secretBytes));
      await _readExpectingField(pending.reader, 41); // pairing_secret_ack

      final credentialPayload = jsonEncode({
        'clientCertPem': pending.identity.certificatePem,
        'clientKeyPem': pending.identity.privateKeyPem,
        'serverCertDerBase64': base64Encode(pending.serverCertDer),
      });

      AppLogger.info('Atv2Pairing', 'Pairing completed id=${device.id}');
      return PairingSuccess(
        device: device.copyWith(isPaired: true),
        secretCredential: credentialPayload,
      );
    } on FormatException {
      throw const PairingRejected();
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw PairingRejected(diagnosticDetail: error.toString());
    } finally {
      await pending.reader.dispose();
      await pending.socket.close();
    }
  }

  @override
  Future<RemoteSession> connect(
    DeviceDescriptor device, {
    String? secretCredential,
  }) async {
    if (secretCredential == null || secretCredential.isEmpty) {
      throw const PairingRequired();
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(secretCredential) as Map<String, dynamic>;
    } catch (_) {
      throw const AuthenticationFailed();
    }

    final clientCertPem = decoded['clientCertPem'] as String?;
    final clientKeyPem = decoded['clientKeyPem'] as String?;
    final serverCertB64 = decoded['serverCertDerBase64'] as String?;
    if (clientCertPem == null ||
        clientKeyPem == null ||
        serverCertB64 == null) {
      throw const AuthenticationFailed();
    }

    final expectedServerDer = base64Decode(serverCertB64);
    final context = SecurityContext()
      ..useCertificateChainBytes(utf8.encode(clientCertPem))
      ..usePrivateKeyBytes(utf8.encode(clientKeyPem));

    final socket = await _connectTls(
      host: device.host,
      port: device.port ?? remotePort,
      context: context,
      onBadCertificate: (cert) {
        final actual = cert.der;
        if (actual.length != expectedServerDer.length) return false;
        for (var i = 0; i < actual.length; i++) {
          if (actual[i] != expectedServerDer[i]) return false;
        }
        return true;
      },
    );

    final reader = _FramedProtoReader(socket);
    try {
      final tvConfig = await _readExpectingField(reader, 1); // remote_configure
      final tvConfigureBytes = tvConfig[1]?.firstOrNull?.bytesValue;
      if (tvConfigureBytes != null) {
        final cfgFields = ProtoWire.parseFields(tvConfigureBytes);
        final tvFeatures = cfgFields[1]?.firstOrNull?.varintValue;
        AppLogger.info('Atv2Remote', 'TV remote_configure code1=$tvFeatures');
      }
      _sendFramed(socket, AndroidTvMessages.remoteConfigure());
      _sendFramed(socket, AndroidTvMessages.remoteSetActive());
    } catch (error) {
      await reader.dispose();
      await socket.close();
      throw TransportDisconnected(diagnosticDetail: error.toString());
    }

    return _AndroidTvV2Session(
      socket: socket,
      reader: reader,
      capabilities: device.capabilities,
    );
  }

  Future<void> _disposePendingPairing(String deviceId) async {
    final existing = _pendingPairings.remove(deviceId);
    if (existing != null) {
      await existing.reader.dispose();
      await existing.socket.close();
    }
  }

  Future<SecureSocket> _connectTls({
    required String host,
    required int port,
    required SecurityContext context,
    required bool Function(X509Certificate) onBadCertificate,
  }) async {
    try {
      return await SecureSocket.connect(
        host,
        port,
        context: context,
        onBadCertificate: onBadCertificate,
        timeout: _ioTimeout,
      );
    } on SocketException catch (e) {
      throw DeviceNotFound(diagnosticDetail: e.message);
    } on HandshakeException catch (e) {
      throw AuthenticationFailed(diagnosticDetail: e.message);
    }
  }

  Future<Map<int, List<ProtoFieldValue>>> _readExpectingField(
    _FramedProtoReader reader,
    int expectedField,
  ) async {
    while (true) {
      final frame = await reader.nextFrame().timeout(_ioTimeout);
      final fields = ProtoWire.parseFields(frame);
      if (fields.containsKey(expectedField)) {
        return fields;
      }
      final status = fields[2]?.firstOrNull?.varintValue;
      if (status != null && status != AndroidTvMessages.statusOk) {
        throw PairingRejected(diagnosticDetail: 'TV returned status $status');
      }
    }
  }

  static void _sendFramed(SecureSocket socket, Uint8List payload) {
    socket.add(ProtoWire.frameMessage(payload));
  }
}

final class _PendingPairingSession {
  _PendingPairingSession({
    required this.socket,
    required this.reader,
    required this.identity,
    required this.serverCertDer,
  });

  final SecureSocket socket;
  final _FramedProtoReader reader;
  final ClientTlsIdentity identity;
  final Uint8List serverCertDer;
}

final class _AndroidTvV2Session implements RemoteSession {
  _AndroidTvV2Session({
    required SecureSocket socket,
    required _FramedProtoReader reader,
    required this.capabilities,
  })  : _socket = socket,
        _reader = reader {
    unawaited(_pumpIncoming());
  }

  final SecureSocket _socket;
  final _FramedProtoReader _reader;

  @override
  final DeviceCapabilities capabilities;

  final _stateController = StreamController<DeviceConnectionState>.broadcast();
  bool _closed = false;

  Completer<int>? _voiceBeginCompleter;
  StreamSubscription<Uint8List>? _voiceSub;
  int? _activeVoiceSessionId;

  @override
  Stream<DeviceConnectionState> get connectionState => _stateController.stream;

  Future<void> _pumpIncoming() async {
    try {
      while (!_closed) {
        final frame = await _reader.nextFrame();
        final fields = ProtoWire.parseFields(frame);
        final ping = fields[8]?.firstOrNull?.bytesValue;
        if (ping != null) {
          final pingFields = ProtoWire.parseFields(ping);
          final val1 = pingFields[1]?.firstOrNull?.varintValue ?? 0;
          _socket.add(
            ProtoWire.frameMessage(AndroidTvMessages.remotePingResponse(val1)),
          );
        }

        final voiceBegin = fields[30]?.firstOrNull?.bytesValue;
        if (voiceBegin != null) {
          final beginFields = ProtoWire.parseFields(voiceBegin);
          final sessionId = beginFields[1]?.firstOrNull?.varintValue ?? 1;
          AppLogger.info('Atv2Voice', 'TV opened voice session=$sessionId');
          final completer = _voiceBeginCompleter;
          if (completer != null && !completer.isCompleted) {
            completer.complete(sessionId);
          }
        }
      }
    } catch (_) {
      if (!_closed && !_stateController.isClosed) {
        _stateController.add(DeviceConnectionState.disconnected);
      }
    }
  }

  @override
  Future<void> sendKey(RemoteKey key) async {
    final code = AndroidTvKeycodes.keyMap[key];
    if (code == null) {
      throw const CommandUnsupported();
    }
    _socket.add(
      ProtoWire.frameMessage(AndroidTvMessages.remoteKeyInject(keyCode: code)),
    );
  }

  @override
  Future<void> launchApp(String appId) async {
    final link = AndroidTvKeycodes.appDeepLinks[appId];
    if (link == null) {
      throw const CommandUnsupported();
    }
    _socket.add(
      ProtoWire.frameMessage(AndroidTvMessages.remoteAppLinkLaunch(link)),
    );
  }

  @override
  Future<bool> startVoiceStream(Stream<Uint8List> pcm8kMonoStream) async {
    await stopVoiceStream();
    final completer = Completer<int>();
    _voiceBeginCompleter = completer;

    AppLogger.info('Atv2Voice', 'Sending KEYCODE_ASSIST to open voice');
    await sendKey(RemoteKey.assistant);

    int sessionId;
    try {
      sessionId = await completer.future.timeout(
        const Duration(milliseconds: 2500),
      );
    } on TimeoutException {
      _voiceBeginCompleter = null;
      AppLogger.warn(
          'Atv2Voice', 'TV did not send RemoteVoiceBegin within 2.5s');
      return false;
    }

    _voiceBeginCompleter = null;
    _activeVoiceSessionId = sessionId;
    _socket.add(
      ProtoWire.frameMessage(
        AndroidTvMessages.remoteVoiceBegin(sessionId: sessionId),
      ),
    );

    _voiceSub = pcm8kMonoStream.listen(
      (chunk) {
        if (_closed || _activeVoiceSessionId != sessionId) return;
        const maxChunk = 16384;
        for (var offset = 0; offset < chunk.length; offset += maxChunk) {
          final end = (offset + maxChunk < chunk.length)
              ? offset + maxChunk
              : chunk.length;
          _socket.add(
            ProtoWire.frameMessage(
              AndroidTvMessages.remoteVoicePayload(
                sessionId: sessionId,
                samples: Uint8List.sublistView(chunk, offset, end),
              ),
            ),
          );
        }
      },
      onDone: () {
        unawaited(stopVoiceStream());
      },
    );
    return true;
  }

  @override
  Future<void> stopVoiceStream() async {
    await _voiceSub?.cancel();
    _voiceSub = null;
    final sessionId = _activeVoiceSessionId;
    _activeVoiceSessionId = null;
    if (sessionId != null && !_closed) {
      _socket.add(
        ProtoWire.frameMessage(
          AndroidTvMessages.remoteVoiceEnd(sessionId: sessionId),
        ),
      );
    }
  }

  @override
  Future<void> disconnect() async {
    if (_closed) return;
    await stopVoiceStream();
    _closed = true;
    await _reader.dispose();
    await _socket.close();
    if (!_stateController.isClosed) {
      _stateController.add(DeviceConnectionState.disconnected);
      await _stateController.close();
    }
  }
}

/// Reads varint length-delimited protobuf frames from a [SecureSocket].
final class _FramedProtoReader {
  _FramedProtoReader(SecureSocket socket) {
    _sub = socket.listen(
      (chunk) {
        _buffer.addAll(chunk);
        _drain();
      },
      onError: (Object error, StackTrace stack) {
        while (_waiters.isNotEmpty) {
          _waiters.removeFirst().completeError(error, stack);
        }
      },
      onDone: () {
        while (_waiters.isNotEmpty) {
          _waiters.removeFirst().completeError(
                const TransportDisconnected(),
              );
        }
      },
    );
  }

  late final StreamSubscription<Uint8List> _sub;
  final List<int> _buffer = [];
  final Queue<Completer<Uint8List>> _waiters = Queue();
  final Queue<Uint8List> _readyFrames = Queue();

  void _drain() {
    while (true) {
      final bytes = Uint8List.fromList(_buffer);
      final decoded = ProtoWire.decodeVarint(bytes);
      if (decoded == null) break;
      final totalLen = decoded.nextOffset + decoded.value;
      if (_buffer.length < totalLen) break;

      final payload = Uint8List.fromList(
        _buffer.sublist(decoded.nextOffset, totalLen),
      );
      _buffer.removeRange(0, totalLen);

      if (_waiters.isNotEmpty) {
        _waiters.removeFirst().complete(payload);
      } else {
        _readyFrames.add(payload);
      }
    }
  }

  Future<Uint8List> nextFrame() {
    if (_readyFrames.isNotEmpty) {
      return Future.value(_readyFrames.removeFirst());
    }
    final completer = Completer<Uint8List>();
    _waiters.add(completer);
    return completer.future;
  }

  Future<void> dispose() async {
    await _sub.cancel();
    while (_waiters.isNotEmpty) {
      _waiters.removeFirst().completeError(const TransportDisconnected());
    }
  }
}
