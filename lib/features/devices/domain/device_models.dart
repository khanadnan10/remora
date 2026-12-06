import 'package:flutter/foundation.dart';

/// Connection & compatibility lifecycle for a TV/streaming box.
enum DeviceConnectionState {
  discovered,
  notPaired,
  pairing,
  paired,
  connecting,
  connected,
  disconnected,
  unsupported,
  error,
}

/// Semantic remote commands decoupled from any wire protocol.
enum RemoteKey {
  up,
  down,
  left,
  right,
  ok,
  back,
  home,
  menu,
  volumeUp,
  volumeDown,
  mute,
  channelUp,
  channelDown,
  power,
  input,
  live,
  record,
  guide,
  playPause,
  assistant,
  digit0,
  digit1,
  digit2,
  digit3,
  digit4,
  digit5,
  digit6,
  digit7,
  digit8,
  digit9,
  red,
  green,
  yellow,
  blue,
}

/// Known streaming app shortcut identifiers.
abstract final class RemoteAppIds {
  static const String netflix = 'netflix';
  static const String youtube = 'youtube';
  static const String primeVideo = 'prime_video';
}

/// Explicit capabilities declared by a verified protocol adapter.
@immutable
class DeviceCapabilities {
  const DeviceCapabilities({
    this.supportedKeys = const {},
    this.supportedApps = const {},
    this.supportsTextInput = false,
    this.supportsVoice = false,
  });

  final Set<RemoteKey> supportedKeys;
  final Set<String> supportedApps;
  final bool supportsTextInput;
  final bool supportsVoice;

  bool supportsKey(RemoteKey key) => supportedKeys.contains(key);
  bool supportsApp(String appId) => supportedApps.contains(appId);
  bool get supportsAppLaunch => supportedApps.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceCapabilities &&
          setEquals(other.supportedKeys, supportedKeys) &&
          setEquals(other.supportedApps, supportedApps) &&
          other.supportsTextInput == supportsTextInput &&
          other.supportsVoice == supportsVoice;

  @override
  int get hashCode => Object.hash(
        Object.hashAllUnordered(supportedKeys),
        Object.hashAllUnordered(supportedApps),
        supportsTextInput,
        supportsVoice,
      );
}

/// Raw endpoint discovered via mDNS/NSD or manual IP entry.
@immutable
class DiscoveredEndpoint {
  const DiscoveredEndpoint({
    required this.host,
    this.port,
    this.displayName,
    this.serviceType,
    this.txtRecords = const {},
    this.isManual = false,
  });

  final String host;
  final int? port;
  final String? displayName;
  final String? serviceType;
  final Map<String, String> txtRecords;
  final bool isManual;
}

/// Identified device ready for compatibility evaluation, pairing, or control.
@immutable
class DeviceDescriptor {
  const DeviceDescriptor({
    required this.id,
    required this.name,
    required this.host,
    this.alias,
    this.port,
    this.protocolId,
    this.isProtocolSupported = false,
    this.isPaired = false,
    this.capabilities = const DeviceCapabilities(),
  });

  /// Stable internal device identifier (never rely solely on transient IP).
  final String id;
  final String name;
  final String? alias;
  final String host;
  final int? port;
  final String? protocolId;
  final bool isProtocolSupported;
  final bool isPaired;
  final DeviceCapabilities capabilities;

  /// User-facing name: prefers non-empty [alias] over hardware [name].
  String get displayName {
    final trimmed = alias?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : name;
  }

  DeviceDescriptor copyWith({
    String? id,
    String? name,
    String? alias,
    bool clearAlias = false,
    String? host,
    int? port,
    String? protocolId,
    bool? isProtocolSupported,
    bool? isPaired,
    DeviceCapabilities? capabilities,
  }) {
    return DeviceDescriptor(
      id: id ?? this.id,
      name: name ?? this.name,
      alias: clearAlias ? null : (alias ?? this.alias),
      host: host ?? this.host,
      port: port ?? this.port,
      protocolId: protocolId ?? this.protocolId,
      isProtocolSupported: isProtocolSupported ?? this.isProtocolSupported,
      isPaired: isPaired ?? this.isPaired,
      capabilities: capabilities ?? this.capabilities,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceDescriptor &&
          other.id == id &&
          other.name == name &&
          other.alias == alias &&
          other.host == host &&
          other.port == port &&
          other.protocolId == protocolId &&
          other.isProtocolSupported == isProtocolSupported &&
          other.isPaired == isPaired &&
          other.capabilities == capabilities;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        alias,
        host,
        port,
        protocolId,
        isProtocolSupported,
        isPaired,
        capabilities,
      );
}

/// Non-secret persisted device metadata stored locally.
@immutable
class SavedDevice {
  const SavedDevice({
    required this.id,
    required this.name,
    required this.lastKnownHost,
    required this.protocolId,
    this.alias,
    this.port,
    this.capabilities = const DeviceCapabilities(),
  });

  final String id;
  final String name;
  final String? alias;
  final String lastKnownHost;
  final int? port;
  final String protocolId;
  final DeviceCapabilities capabilities;

  String get displayName {
    final trimmed = alias?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : name;
  }

  DeviceDescriptor toDescriptor({bool isPaired = true}) => DeviceDescriptor(
        id: id,
        name: name,
        alias: alias,
        host: lastKnownHost,
        port: port,
        protocolId: protocolId,
        isProtocolSupported: true,
        isPaired: isPaired,
        capabilities: capabilities,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (alias != null) 'alias': alias,
        'lastKnownHost': lastKnownHost,
        'port': port,
        'protocolId': protocolId,
        'supportedKeys': capabilities.supportedKeys.map((k) => k.name).toList(),
        'supportedApps': capabilities.supportedApps.toList(),
        'supportsTextInput': capabilities.supportsTextInput,
        'supportsVoice': capabilities.supportsVoice,
      };

  factory SavedDevice.fromJson(Map<String, dynamic> json) {
    final keyNames = (json['supportedKeys'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toSet();
    final keys =
        RemoteKey.values.where((k) => keyNames.contains(k.name)).toSet();
    final apps = (json['supportedApps'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toSet();

    return SavedDevice(
      id: json['id'] as String,
      name: json['name'] as String,
      alias: json['alias'] as String?,
      lastKnownHost: json['lastKnownHost'] as String,
      port: json['port'] as int?,
      protocolId: json['protocolId'] as String,
      capabilities: DeviceCapabilities(
        supportedKeys: keys,
        supportedApps: apps,
        supportsTextInput: json['supportsTextInput'] as bool? ?? false,
        supportsVoice: json['supportsVoice'] as bool? ?? false,
      ),
    );
  }
}
