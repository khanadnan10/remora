import 'dart:convert';
import 'dart:typed_data';

/// Minimal Protobuf wire-format encoder/decoder and varint-framed TCP helper
/// for Android TV Remote Protocol v2.
abstract final class ProtoWire {
  static const int wireVarint = 0;
  static const int wireLengthDelimited = 2;

  static Uint8List encodeVarint(int value) {
    var v = value;
    final out = BytesBuilder(copy: false);
    while (true) {
      if ((v & ~0x7F) == 0) {
        out.addByte(v);
        break;
      }
      out.addByte((v & 0x7F) | 0x80);
      v = v >>> 7;
    }
    return out.toBytes();
  }

  /// Decodes a varint starting at [offset]. Returns `(value, nextOffset)` or
  /// `null` if [bytes] does not contain a complete varint yet.
  static ({int value, int nextOffset})? decodeVarint(
    Uint8List bytes, [
    int offset = 0,
  ]) {
    var result = 0;
    var shift = 0;
    var index = offset;
    while (index < bytes.length) {
      final byte = bytes[index++];
      result |= (byte & 0x7F) << shift;
      if ((byte & 0x80) == 0) {
        return (value: result, nextOffset: index);
      }
      shift += 7;
      if (shift > 63) {
        throw const FormatException('Malformed varint');
      }
    }
    return null;
  }

  static Uint8List frameMessage(Uint8List payload) {
    final header = encodeVarint(payload.length);
    final framed = Uint8List(header.length + payload.length);
    framed.setAll(0, header);
    framed.setAll(header.length, payload);
    return framed;
  }

  static void writeVarintField(BytesBuilder out, int fieldNumber, int value) {
    out.add(encodeVarint((fieldNumber << 3) | wireVarint));
    out.add(encodeVarint(value));
  }

  static void writeBytesField(
    BytesBuilder out,
    int fieldNumber,
    List<int> bytes,
  ) {
    out.add(encodeVarint((fieldNumber << 3) | wireLengthDelimited));
    out.add(encodeVarint(bytes.length));
    out.add(bytes);
  }

  static void writeStringField(
    BytesBuilder out,
    int fieldNumber,
    String value,
  ) {
    writeBytesField(out, fieldNumber, utf8.encode(value));
  }

  static void writeMessageField(
    BytesBuilder out,
    int fieldNumber,
    Uint8List messageBytes,
  ) {
    writeBytesField(out, fieldNumber, messageBytes);
  }

  /// Parses top-level wire fields from a protobuf message payload.
  static Map<int, List<ProtoFieldValue>> parseFields(Uint8List bytes) {
    final result = <int, List<ProtoFieldValue>>{};
    var offset = 0;
    while (offset < bytes.length) {
      final tagDecoded = decodeVarint(bytes, offset);
      if (tagDecoded == null) {
        throw const FormatException('Truncated protobuf tag');
      }
      offset = tagDecoded.nextOffset;
      final fieldNumber = tagDecoded.value >>> 3;
      final wireType = tagDecoded.value & 0x07;

      switch (wireType) {
        case wireVarint:
          final valDecoded = decodeVarint(bytes, offset);
          if (valDecoded == null) {
            throw const FormatException('Truncated protobuf varint');
          }
          offset = valDecoded.nextOffset;
          result.putIfAbsent(fieldNumber, () => []).add(
                ProtoFieldValue.varint(valDecoded.value),
              );
        case wireLengthDelimited:
          final lenDecoded = decodeVarint(bytes, offset);
          if (lenDecoded == null) {
            throw const FormatException('Truncated protobuf length');
          }
          offset = lenDecoded.nextOffset;
          final end = offset + lenDecoded.value;
          if (end > bytes.length) {
            throw const FormatException('Truncated protobuf payload');
          }
          final slice = Uint8List.sublistView(bytes, offset, end);
          offset = end;
          result.putIfAbsent(fieldNumber, () => []).add(
                ProtoFieldValue.bytes(slice),
              );
        case 1:
          // 64-bit fixed
          offset += 8;
        case 5:
          // 32-bit fixed
          offset += 4;
        default:
          throw FormatException('Unsupported wire type: $wireType');
      }
    }
    return result;
  }
}

final class ProtoFieldValue {
  const ProtoFieldValue.varint(this.varintValue) : bytesValue = null;
  const ProtoFieldValue.bytes(this.bytesValue) : varintValue = null;

  final int? varintValue;
  final Uint8List? bytesValue;
}
