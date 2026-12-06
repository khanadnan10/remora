/// Typed domain failures for discovery, pairing, and remote control.
///
/// Translates technical errors into short user-facing messages while keeping
/// non-secret diagnostic details available for troubleshooting.
sealed class AppFailure implements Exception {
  const AppFailure({
    required this.userMessage,
    this.diagnosticDetail,
  });

  final String userMessage;
  final String? diagnosticDetail;

  @override
  String toString() => '$runtimeType($userMessage)';
}

final class NetworkPermissionDenied extends AppFailure {
  const NetworkPermissionDenied({super.diagnosticDetail})
      : super(
          userMessage:
              'Local network permission is required to find TVs on your Wi-Fi.',
        );
}

final class MicrophonePermissionDenied extends AppFailure {
  const MicrophonePermissionDenied({super.diagnosticDetail})
      : super(
          userMessage:
              'Microphone permission is required for voice search on your TV.',
        );
}

final class NoActiveNetwork extends AppFailure {
  const NoActiveNetwork({super.diagnosticDetail})
      : super(
          userMessage:
              'Connect your phone to the same Wi-Fi network as your TV.',
        );
}

final class DiscoveryTimeout extends AppFailure {
  const DiscoveryTimeout({super.diagnosticDetail})
      : super(
          userMessage:
              'No compatible TVs responded in time. Try refreshing or Add IP.',
        );
}

final class DeviceNotFound extends AppFailure {
  const DeviceNotFound({super.diagnosticDetail})
      : super(
          userMessage: 'Could not reach that device on your local network.',
        );
}

final class UnsupportedProtocol extends AppFailure {
  const UnsupportedProtocol({super.diagnosticDetail})
      : super(
          userMessage:
              'This device was found, but its control protocol is not supported yet.',
        );
}

final class PairingRequired extends AppFailure {
  const PairingRequired({super.diagnosticDetail})
      : super(userMessage: 'Pair with this TV before sending commands.');
}

final class PairingRejected extends AppFailure {
  const PairingRejected({super.diagnosticDetail})
      : super(
          userMessage:
              'Pairing was rejected or the code was incorrect. Try again.',
        );
}

final class PairingTimeout extends AppFailure {
  const PairingTimeout({super.diagnosticDetail})
      : super(
          userMessage: 'Pairing timed out before confirmation on the TV.',
        );
}

final class AuthenticationFailed extends AppFailure {
  const AuthenticationFailed({super.diagnosticDetail})
      : super(
          userMessage:
              'Stored pairing credentials are no longer valid. Pair again.',
        );
}

final class CommandUnsupported extends AppFailure {
  const CommandUnsupported({super.diagnosticDetail})
      : super(
          userMessage: 'This control is not supported by the connected TV.',
        );
}

final class TransportDisconnected extends AppFailure {
  const TransportDisconnected({super.diagnosticDetail})
      : super(userMessage: 'Connection to the TV was lost.');
}

final class CommandTimeout extends AppFailure {
  const CommandTimeout({super.diagnosticDetail})
      : super(userMessage: 'The TV did not respond to that command in time.');
}

final class InvalidHostInput extends AppFailure {
  const InvalidHostInput({super.diagnosticDetail})
      : super(
          userMessage:
              'Enter a valid local IPv4 address (e.g. 192.168.1.x) or .local hostname.',
        );
}
