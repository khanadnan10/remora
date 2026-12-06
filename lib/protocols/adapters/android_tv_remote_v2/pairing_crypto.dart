import 'dart:convert';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';

/// Client mTLS identity (PEM-encoded X.509 cert + PKCS#1/8 RSA private key).
final class ClientTlsIdentity {
  const ClientTlsIdentity({
    required this.certificatePem,
    required this.privateKeyPem,
    required this.modulus,
    required this.exponent,
  });

  final String certificatePem;
  final String privateKeyPem;
  final BigInt modulus;
  final BigInt exponent;
}

/// Cryptographic helpers for Android TV Remote Protocol v2 pairing & mTLS.
abstract final class PairingCrypto {
  static final RegExp _hex6Pattern = RegExp(r'^[0-9a-fA-F]{6}$');

  /// Generates a self-signed RSA-2048 client certificate and private key.
  static ClientTlsIdentity generateClientIdentity({
    String commonName = 'remora',
  }) {
    final pair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    final privateKey = pair.privateKey as RSAPrivateKey;
    final publicKey = pair.publicKey as RSAPublicKey;

    final csr = X509Utils.generateRsaCsrPem(
      {'CN': commonName},
      privateKey,
      publicKey,
    );
    final certPem = X509Utils.generateSelfSignedCertificate(
      privateKey,
      csr,
      3650,
    );
    final keyPem = CryptoUtils.encodeRSAPrivateKeyToPem(privateKey);

    return ClientTlsIdentity(
      certificatePem: certPem,
      privateKeyPem: keyPem,
      modulus: publicKey.modulus!,
      exponent: publicKey.exponent!,
    );
  }

  /// Extracts RSA modulus and exponent from a PEM-encoded X.509 certificate.
  static ({BigInt modulus, BigInt exponent}) extractRsaFromPem(String pem) {
    final cert = X509Utils.x509CertificateFromPem(pem);
    final pubKey = CryptoUtils.rsaPublicKeyFromDERBytes(
      Uint8List.fromList(
        CryptoUtils.getBytesFromPEMString(
          cert.tbsCertificate!.subjectPublicKeyInfo.bytes ?? '',
          checkHeader: false,
        ),
      ),
    );
    return (modulus: pubKey.modulus!, exponent: pubKey.exponent!);
  }

  /// Extracts RSA modulus and exponent from DER-encoded X.509 bytes.
  static ({BigInt modulus, BigInt exponent}) extractRsaFromDer(
    Uint8List derBytes,
  ) {
    final b64 = base64Encode(derBytes);
    final pem = '-----BEGIN CERTIFICATE-----\n$b64\n-----END CERTIFICATE-----';
    final cert = X509Utils.x509CertificateFromPem(pem);
    final spki = cert.tbsCertificate!.subjectPublicKeyInfo;
    final pubKey = CryptoUtils.rsaPublicKeyFromDERBytes(
      Uint8List.fromList(hexToBytes(spki.bytes!)),
    );
    return (modulus: pubKey.modulus!, exponent: pubKey.exponent!);
  }

  /// Computes the 32-byte SHA-256 pairing secret for a 6-character hex PIN.
  ///
  /// Throws [FormatException] if [pin] is not 6 hex characters or if the
  /// first byte of the digest does not match the first byte of [pin].
  static Uint8List computePairingSecret({
    required BigInt clientModulus,
    required BigInt clientExponent,
    required BigInt serverModulus,
    required BigInt serverExponent,
    required String pin,
  }) {
    final trimmed = pin.trim();
    if (!_hex6Pattern.hasMatch(trimmed)) {
      throw const FormatException('Pairing code must be 6 hex characters.');
    }

    final pinBytes = hexToBytes(trimmed);
    final input = BytesBuilder(copy: false)
      ..add(bigIntToUnsignedBytes(clientModulus))
      ..add(bigIntToUnsignedBytes(clientExponent))
      ..add(bigIntToUnsignedBytes(serverModulus))
      ..add(bigIntToUnsignedBytes(serverExponent))
      ..add(pinBytes.sublist(1));

    final digest = Uint8List.fromList(sha256.convert(input.toBytes()).bytes);
    if (digest[0] != pinBytes[0]) {
      throw const FormatException('Incorrect pairing code.');
    }
    return digest;
  }

  static Uint8List bigIntToUnsignedBytes(BigInt value) {
    var hex = value.toRadixString(16);
    if (hex.length.isOdd) hex = '0$hex';
    return hexToBytes(hex);
  }

  static Uint8List hexToBytes(String hex) {
    final clean = hex.replaceAll(RegExp(r'\s+'), '');
    final out = Uint8List(clean.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }
}
