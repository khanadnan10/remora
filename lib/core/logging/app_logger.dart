import 'package:flutter/foundation.dart';

/// Structured local-only logger with redaction.
///
/// Never logs pairing PINs, tokens, private keys, certificates, or credential
/// payloads per `SECURITY_PRIVACY.md`.
abstract final class AppLogger {
  static final RegExp _secretKeyPattern = RegExp(
    r'(pin|token|secret|password|cert|certificate|private_key|credential)=[^,\s}]+',
    caseSensitive: false,
  );

  static void info(String tag, String message) {
    _log('INFO', tag, message);
  }

  static void warn(String tag, String message) {
    _log('WARN', tag, message);
  }

  static void error(String tag, String message, [Object? error]) {
    final redactedError = error == null ? '' : ' | ${redact(error.toString())}';
    _log('ERROR', tag, '$message$redactedError');
  }

  /// Redacts sensitive key-value pairs from diagnostic strings.
  @visibleForTesting
  static String redact(String input) {
    return input.replaceAllMapped(
      _secretKeyPattern,
      (m) => '${m.group(1)}=[REDACTED]',
    );
  }

  static void _log(String level, String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$level][$tag] ${redact(message)}');
    }
  }
}
