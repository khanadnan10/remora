import 'dart:io';

/// Validates user-entered manual IP/host values for local-network discovery.
///
/// Rejects public IP ranges and malformed inputs per `PRD.md` & `SECURITY_PRIVACY.md`.
abstract final class HostValidator {
  static final RegExp _localHostnamePattern = RegExp(
    r'^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.local$',
  );

  /// Returns the trimmed host if it is a private/link-local IPv4 address or a
  /// `.local` mDNS hostname; otherwise returns `null`.
  static String? normalizeLocalHost(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final parsedIp = InternetAddress.tryParse(trimmed);
    if (parsedIp != null) {
      if (parsedIp.type != InternetAddressType.IPv4) {
        return null;
      }
      return _isPrivateOrLinkLocalIpv4(parsedIp.rawAddress) ? trimmed : null;
    }

    if (_localHostnamePattern.hasMatch(trimmed)) {
      return trimmed;
    }

    return null;
  }

  static bool _isPrivateOrLinkLocalIpv4(List<int> octets) {
    if (octets.length != 4) return false;
    final a = octets[0];
    final b = octets[1];

    // 10.0.0.0/8
    if (a == 10) return true;
    // 172.16.0.0/12
    if (a == 172 && b >= 16 && b <= 31) return true;
    // 192.168.0.0/16
    if (a == 192 && b == 168) return true;
    // 169.254.0.0/16 (link-local)
    if (a == 169 && b == 254) return true;

    return false;
  }
}
