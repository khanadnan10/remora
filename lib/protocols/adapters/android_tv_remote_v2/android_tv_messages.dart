import 'dart:typed_data';

import 'proto_wire.dart';

/// Protobuf message builders for Android TV Remote Protocol v2
/// (`pairingmessage.proto` and `remotemessage.proto`).
abstract final class AndroidTvMessages {
  static const int statusOk = 200;
  static const int protocolVersion = 2;

  static Uint8List pairingRequest({
    required String serviceName,
    required String clientName,
  }) {
    final req = BytesBuilder(copy: false);
    ProtoWire.writeStringField(req, 1, serviceName);
    ProtoWire.writeStringField(req, 2, clientName);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(msg, 1, protocolVersion);
    ProtoWire.writeVarintField(msg, 2, statusOk);
    ProtoWire.writeMessageField(msg, 10, req.toBytes());
    return msg.toBytes();
  }

  static Uint8List pairingOption() {
    final encoding = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(encoding, 1, 3); // ENCODING_TYPE_HEXADECIMAL
    ProtoWire.writeVarintField(encoding, 2, 6); // 6-char hex PIN

    final option = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(option, 1, encoding.toBytes());
    ProtoWire.writeVarintField(option, 3, 1); // ROLE_TYPE_INPUT

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(msg, 1, protocolVersion);
    ProtoWire.writeVarintField(msg, 2, statusOk);
    ProtoWire.writeMessageField(msg, 20, option.toBytes());
    return msg.toBytes();
  }

  static Uint8List pairingConfiguration() {
    final encoding = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(encoding, 1, 3); // ENCODING_TYPE_HEXADECIMAL
    ProtoWire.writeVarintField(encoding, 2, 6);

    final config = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(config, 1, encoding.toBytes());
    ProtoWire.writeVarintField(config, 2, 1); // ROLE_TYPE_INPUT

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(msg, 1, protocolVersion);
    ProtoWire.writeVarintField(msg, 2, statusOk);
    ProtoWire.writeMessageField(msg, 30, config.toBytes());
    return msg.toBytes();
  }

  static Uint8List pairingSecret(Uint8List secretBytes) {
    final secret = BytesBuilder(copy: false);
    ProtoWire.writeBytesField(secret, 1, secretBytes);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(msg, 1, protocolVersion);
    ProtoWire.writeVarintField(msg, 2, statusOk);
    ProtoWire.writeMessageField(msg, 40, secret.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteConfigure({
    int code1 = 639,
    String model = 'Remora',
    String vendor = 'Remora',
    String packageName = 'com.remora.remora',
    String appVersion = '1.0.0',
  }) {
    final deviceInfo = BytesBuilder(copy: false);
    ProtoWire.writeStringField(deviceInfo, 1, model);
    ProtoWire.writeStringField(deviceInfo, 2, vendor);
    ProtoWire.writeVarintField(deviceInfo, 3, 1);
    ProtoWire.writeStringField(deviceInfo, 4, '1');
    ProtoWire.writeStringField(deviceInfo, 5, packageName);
    ProtoWire.writeStringField(deviceInfo, 6, appVersion);

    final configure = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(configure, 1, code1);
    ProtoWire.writeMessageField(configure, 2, deviceInfo.toBytes());

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 1, configure.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteSetActive({int active = 639}) {
    final setActive = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(setActive, 1, active);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 2, setActive.toBytes());
    return msg.toBytes();
  }

  static Uint8List remotePingResponse(int val1) {
    final pong = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(pong, 1, val1);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 9, pong.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteKeyInject({
    required int keyCode,
    int direction = 3, // SHORT
  }) {
    final inject = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(inject, 1, keyCode);
    ProtoWire.writeVarintField(inject, 2, direction);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 10, inject.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteAppLinkLaunch(String appLink) {
    final launch = BytesBuilder(copy: false);
    ProtoWire.writeStringField(launch, 1, appLink);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 90, launch.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteVoiceBegin({int sessionId = 1}) {
    final begin = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(begin, 1, sessionId);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 30, begin.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteVoicePayload({
    required int sessionId,
    required Uint8List samples,
  }) {
    final payload = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(payload, 1, sessionId);
    ProtoWire.writeBytesField(payload, 2, samples);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 31, payload.toBytes());
    return msg.toBytes();
  }

  static Uint8List remoteVoiceEnd({int sessionId = 1}) {
    final end = BytesBuilder(copy: false);
    ProtoWire.writeVarintField(end, 1, sessionId);

    final msg = BytesBuilder(copy: false);
    ProtoWire.writeMessageField(msg, 32, end.toBytes());
    return msg.toBytes();
  }
}
