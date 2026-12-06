import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remora/features/devices/domain/device_models.dart';
import 'package:remora/protocols/adapters/android_tv_remote_v2/android_tv_keycodes.dart';
import 'package:remora/protocols/adapters/android_tv_remote_v2/android_tv_messages.dart';
import 'package:remora/protocols/adapters/android_tv_remote_v2/android_tv_remote_v2_protocol.dart';
import 'package:remora/protocols/adapters/android_tv_remote_v2/pairing_crypto.dart';
import 'package:remora/protocols/adapters/android_tv_remote_v2/proto_wire.dart';

void main() {
  group('ProtoWire', () {
    test('frames and parses varint and bytes fields round-trip', () {
      final msg = AndroidTvMessages.remoteKeyInject(keyCode: 23, direction: 3);
      final framed = ProtoWire.frameMessage(msg);

      final len = ProtoWire.decodeVarint(framed)!;
      expect(len.value, msg.length);

      final payload = Uint8List.sublistView(framed, len.nextOffset);
      final fields = ProtoWire.parseFields(payload);
      expect(fields.containsKey(10), isTrue);

      final injectFields = ProtoWire.parseFields(fields[10]!.first.bytesValue!);
      expect(injectFields[1]!.first.varintValue, 23);
      expect(injectFields[2]!.first.varintValue, 3);
    });

    test('encodes RemoteVoiceBegin, Payload, and End fields', () {
      final begin = ProtoWire.parseFields(
        AndroidTvMessages.remoteVoiceBegin(sessionId: 7),
      );
      expect(begin.containsKey(30), isTrue);

      final payload = ProtoWire.parseFields(
        AndroidTvMessages.remoteVoicePayload(
          sessionId: 7,
          samples: Uint8List.fromList([1, 2, 3, 4]),
        ),
      );
      expect(payload.containsKey(31), isTrue);
      final inner = ProtoWire.parseFields(payload[31]!.first.bytesValue!);
      expect(inner[1]!.first.varintValue, 7);
      expect(inner[2]!.first.bytesValue, [1, 2, 3, 4]);

      final end = ProtoWire.parseFields(
        AndroidTvMessages.remoteVoiceEnd(sessionId: 7),
      );
      expect(end.containsKey(32), isTrue);
    });
  });

  group('PairingCrypto', () {
    test('computePairingSecret validates first byte of SHA-256 against PIN',
        () {
      final clientMod = BigInt.from(0x1234);
      final clientExp = BigInt.from(0x010001);
      final serverMod = BigInt.from(0x5678);
      final serverExp = BigInt.from(0x010001);

      const suffixHex = 'abcd';
      final input = BytesBuilder()
        ..add(PairingCrypto.bigIntToUnsignedBytes(clientMod))
        ..add(PairingCrypto.bigIntToUnsignedBytes(clientExp))
        ..add(PairingCrypto.bigIntToUnsignedBytes(serverMod))
        ..add(PairingCrypto.bigIntToUnsignedBytes(serverExp))
        ..add(PairingCrypto.hexToBytes(suffixHex));

      final expectedDigest = sha256.convert(input.toBytes()).bytes;
      final firstByteHex = expectedDigest[0].toRadixString(16).padLeft(2, '0');
      final validPin = '$firstByteHex$suffixHex';

      final secret = PairingCrypto.computePairingSecret(
        clientModulus: clientMod,
        clientExponent: clientExp,
        serverModulus: serverMod,
        serverExponent: serverExp,
        pin: validPin,
      );

      expect(secret, expectedDigest);

      expect(
        () => PairingCrypto.computePairingSecret(
          clientModulus: clientMod,
          clientExponent: clientExp,
          serverModulus: serverMod,
          serverExponent: serverExp,
          pin: '000000', // almost certainly wrong first byte
        ),
        throwsFormatException,
      );
    });
  });

  group('AndroidTvRemoteV2Protocol', () {
    test('supports _androidtvremote2._tcp and identifies device', () async {
      final protocol = AndroidTvRemoteV2Protocol();
      const endpoint = DiscoveredEndpoint(
        host: '192.168.1.9',
        port: 6466,
        displayName: 'XStream_Smart_Box_001',
        serviceType: '_androidtvremote2._tcp.local.',
      );

      expect(protocol.supportsEndpoint(endpoint), isTrue);

      final descriptor = await protocol.identify(endpoint);
      expect(descriptor.isProtocolSupported, isTrue);
      expect(descriptor.protocolId, 'android_tv_remote_v2');
      expect(descriptor.capabilities.supportsKey(RemoteKey.ok), isTrue);
      expect(descriptor.capabilities.supportsKey(RemoteKey.home), isTrue);
      expect(AndroidTvKeycodes.keyMap[RemoteKey.ok], 23);
    });
  });
}
