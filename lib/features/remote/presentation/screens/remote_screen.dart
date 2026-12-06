import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/permissions/app_settings_launcher.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/remote_session_state.dart';
import '../widgets/app_shortcut_logos.dart';
import '../widgets/dpad_cluster.dart';
import '../widgets/remote_buttons.dart';
import '../widgets/voice_listening_bar.dart';

/// Physical-remote-inspired control screen matching `design/remora_ui.png`
/// and `DESIGN_SYSTEM.md`.
class RemoteScreen extends ConsumerStatefulWidget {
  const RemoteScreen({
    super.key,
    required this.device,
  });

  final DeviceDescriptor device;

  @override
  ConsumerState<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends ConsumerState<RemoteScreen> {
  bool _isMicDialogOpen = false;
  String? _pendingDisconnectMessage;

  @override
  Widget build(BuildContext context) {
    final device = widget.device;
    ref.listen<RemoteSessionState>(
      remoteSessionProvider(device),
      (previous, next) {
        if (next is RemoteDisconnected && context.mounted) {
          final message =
              next.failure?.userMessage ?? 'Disconnected from ${device.name}.';
          if (_isMicDialogOpen) {
            _pendingDisconnectMessage = message;
            return;
          }
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
          context.go('/find-tvs');
        } else if (next is RemoteConnected &&
            next.lastCommandError is MicrophonePermissionDenied &&
            (previous is! RemoteConnected ||
                previous.lastCommandError is! MicrophonePermissionDenied) &&
            !_isMicDialogOpen &&
            context.mounted) {
          _showMicrophoneRationaleDialog(context);
        }
      },
    );

    final savedDevices =
        ref.watch(savedDevicesProvider).valueOrNull ?? const [];
    final savedMatch = savedDevices.where((s) => s.id == device.id).firstOrNull;
    final effectiveDevice = savedMatch != null
        ? device.copyWith(
            alias: savedMatch.alias, clearAlias: savedMatch.alias == null)
        : device;

    final sessionState = ref.watch(remoteSessionProvider(device));
    final controller = ref.read(remoteSessionProvider(device).notifier);

    final isConnected = sessionState is RemoteConnected;
    final isVoiceListening =
        sessionState is RemoteConnected && sessionState.isVoiceListening;
    final capabilities = sessionState is RemoteConnected
        ? sessionState.capabilities
        : device.capabilities;

    bool keyEnabled(RemoteKey key) =>
        isConnected && capabilities.supportsKey(key);

    bool appEnabled(String appId) =>
        isConnected && capabilities.supportsApp(appId);

    void pressKey(RemoteKey key) => controller.sendKey(key);

    final canPop =
        GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          await controller.disconnect();
          if (context.mounted) {
            context.go('/find-tvs');
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      isConnected ? AppColors.success : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _connectionLabel(sessionState),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isConnected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
              ),
            ],
          ),
          actions: [
            PopupMenuButton<_RemoteMenuAction>(
              tooltip: 'Connection options',
              onSelected: (action) async {
                switch (action) {
                  case _RemoteMenuAction.rename:
                    if (context.mounted) {
                      await _showRenameDialog(context, ref, effectiveDevice);
                    }
                  case _RemoteMenuAction.reconnect:
                    await controller.connect();
                  case _RemoteMenuAction.diagnostics:
                    if (context.mounted) {
                      _showDiagnostics(context, effectiveDevice, sessionState);
                    }
                  case _RemoteMenuAction.forget:
                    await controller.disconnect();
                    await ref.read(savedDevicesStoreProvider).forget(device.id);
                    ref.invalidate(savedDevicesProvider);
                    await ref.read(savedDevicesProvider.future);
                    if (context.mounted) {
                      context.go('/find-tvs');
                    }
                    ref.invalidate(discoveryControllerProvider);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _RemoteMenuAction.rename,
                  child: Text('Rename device'),
                ),
                PopupMenuItem(
                  value: _RemoteMenuAction.reconnect,
                  child: Text('Reconnect'),
                ),
                PopupMenuItem(
                  value: _RemoteMenuAction.diagnostics,
                  child: Text('Device diagnostics'),
                ),
                PopupMenuItem(
                  value: _RemoteMenuAction.forget,
                  child: Text('Forget device'),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (sessionState is RemoteDisconnected)
                _ConnectionBanner(
                  message: sessionState.failure?.userMessage ??
                      'Disconnected from ${device.name}.',
                  onRetry: controller.connect,
                )
              else if (sessionState is RemoteReconnecting)
                _ConnectionBanner(
                  message:
                      'Reconnecting (${sessionState.attempt}/${sessionState.maxAttempts})...',
                )
              else if (sessionState is RemoteConnected &&
                  sessionState.lastCommandError != null)
                _ConnectionBanner(
                  message: sessionState.lastCommandError!.userMessage,
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 340),
                          child: Column(
                            children: [
                              // Group 1: Power / AV Input / Mute
                              _ButtonRow(
                                children: [
                                  RemotePillButton(
                                    label: 'Power',
                                    isCircular: true,
                                    enabled: keyEnabled(RemoteKey.power),
                                    onPressed: () => pressKey(RemoteKey.power),
                                    child: const Icon(
                                      CupertinoIcons.power,
                                      color: AppColors.powerRed,
                                    ),
                                  ),
                                  RemotePillButton(
                                    label: 'av/input',
                                    enabled: keyEnabled(RemoteKey.input),
                                    onPressed: () => pressKey(RemoteKey.input),
                                    child: const Text('av/\u21BA'),
                                  ),
                                  RemotePillButton(
                                    label: 'Mute',
                                    isCircular: true,
                                    enabled: keyEnabled(RemoteKey.mute),
                                    onPressed: () => pressKey(RemoteKey.mute),
                                    child: const Icon(
                                        CupertinoIcons.speaker_slash),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // Group 2: Live / Record / Guide
                              _ButtonRow(
                                children: [
                                  RemotePillButton(
                                    label: 'live',
                                    enabled: keyEnabled(RemoteKey.live),
                                    onPressed: () => pressKey(RemoteKey.live),
                                  ),
                                  RemotePillButton(
                                    label: 'rec',
                                    enabled: keyEnabled(RemoteKey.record),
                                    onPressed: () => pressKey(RemoteKey.record),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.circle,
                                          size: 10,
                                          color: AppColors.recordRed,
                                        ),
                                        SizedBox(width: 6),
                                        Text('rec'),
                                      ],
                                    ),
                                  ),
                                  RemotePillButton(
                                    label: 'guide',
                                    enabled: keyEnabled(RemoteKey.guide),
                                    onPressed: () => pressKey(RemoteKey.guide),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Group 3: D-pad + OK
                              DPadCluster(
                                onKey: pressKey,
                                isKeyEnabled: keyEnabled,
                              ),
                              const SizedBox(height: 20),

                              // Group 4: Back / Assistant / Menu
                              _ButtonRow(
                                children: [
                                  RemotePillButton(
                                    label: 'Back',
                                    isCircular: true,
                                    enabled: keyEnabled(RemoteKey.back),
                                    onPressed: () => pressKey(RemoteKey.back),
                                    child: const Icon(CupertinoIcons.back),
                                  ),
                                  RemotePillButton(
                                    label: isVoiceListening
                                        ? 'Stop listening'
                                        : 'Assistant',
                                    isCircular: true,
                                    enabled: keyEnabled(RemoteKey.assistant) &&
                                        capabilities.supportsVoice,
                                    onPressed: controller.toggleVoice,
                                    child: isVoiceListening
                                        ? const Icon(
                                            CupertinoIcons.mic,
                                            color: AppColors.primary,
                                          )
                                        : const _AssistantDotsIcon(),
                                  ),
                                  RemotePillButton(
                                    label: 'Menu',
                                    isCircular: true,
                                    enabled: keyEnabled(RemoteKey.menu),
                                    onPressed: () => pressKey(RemoteKey.menu),
                                    child: const Icon(CupertinoIcons.bars),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Group 5: VOL / Home / CH
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  RemoteRockerPill(
                                    title: 'VOL',
                                    upLabel: 'Volume Up',
                                    downLabel: 'Volume Down',
                                    upEnabled: keyEnabled(RemoteKey.volumeUp),
                                    downEnabled:
                                        keyEnabled(RemoteKey.volumeDown),
                                    onUp: () => pressKey(RemoteKey.volumeUp),
                                    onDown: () =>
                                        pressKey(RemoteKey.volumeDown),
                                  ),
                                  RemotePillButton(
                                    label: 'Home',
                                    isCircular: true,
                                    enabled: keyEnabled(RemoteKey.home),
                                    onPressed: () => pressKey(RemoteKey.home),
                                    child: const Icon(CupertinoIcons.home),
                                  ),
                                  RemoteRockerPill(
                                    title: 'CH',
                                    upLabel: 'Channel Up',
                                    downLabel: 'Channel Down',
                                    upEnabled: keyEnabled(RemoteKey.channelUp),
                                    downEnabled:
                                        keyEnabled(RemoteKey.channelDown),
                                    onUp: () => pressKey(RemoteKey.channelUp),
                                    onDown: () =>
                                        pressKey(RemoteKey.channelDown),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Group 6: Netflix / YouTube / Prime Video
                              _ButtonRow(
                                children: [
                                  RemotePillButton(
                                    label: 'Netflix',
                                    width: 88,
                                    enabled: appEnabled(RemoteAppIds.netflix),
                                    onPressed: () => controller
                                        .launchApp(RemoteAppIds.netflix),
                                    child: const NetflixLogo(),
                                  ),
                                  RemotePillButton(
                                    label: 'YouTube',
                                    width: 88,
                                    enabled: appEnabled(RemoteAppIds.youtube),
                                    onPressed: () => controller
                                        .launchApp(RemoteAppIds.youtube),
                                    child: const YouTubeLogo(),
                                  ),
                                  RemotePillButton(
                                    label: 'Prime Video',
                                    width: 88,
                                    enabled:
                                        appEnabled(RemoteAppIds.primeVideo),
                                    onPressed: () => controller
                                        .launchApp(RemoteAppIds.primeVideo),
                                    child: const PrimeVideoLogo(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Group 7 & 8: Numeric keypad + bottom Mute / 0 / Color dots
                              for (final row in const [
                                [
                                  (label: '1', key: RemoteKey.digit1),
                                  (label: '2', key: RemoteKey.digit2),
                                  (label: '3', key: RemoteKey.digit3),
                                ],
                                [
                                  (label: '4', key: RemoteKey.digit4),
                                  (label: '5', key: RemoteKey.digit5),
                                  (label: '6', key: RemoteKey.digit6),
                                ],
                                [
                                  (label: '7', key: RemoteKey.digit7),
                                  (label: '8', key: RemoteKey.digit8),
                                  (label: '9', key: RemoteKey.digit9),
                                ],
                              ]) ...[
                                _ButtonRow(
                                  children: [
                                    for (final item in row)
                                      RemotePillButton(
                                        label: item.label,
                                        enabled: keyEnabled(item.key),
                                        onPressed: () => pressKey(item.key),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                              ],

                              // Bottom row: Mute, 0, Color function keys
                              _ButtonRow(
                                children: [
                                  RemotePillButton(
                                    label: 'Mute',
                                    enabled: keyEnabled(RemoteKey.mute),
                                    onPressed: () => pressKey(RemoteKey.mute),
                                    child: const Icon(
                                        CupertinoIcons.speaker_slash),
                                  ),
                                  RemotePillButton(
                                    label: '0',
                                    enabled: keyEnabled(RemoteKey.digit0),
                                    onPressed: () => pressKey(RemoteKey.digit0),
                                  ),
                                  RemotePillButton(
                                    label: 'Color functions',
                                    enabled: keyEnabled(RemoteKey.red) ||
                                        keyEnabled(RemoteKey.yellow) ||
                                        keyEnabled(RemoteKey.blue),
                                    onPressed: () => pressKey(RemoteKey.red),
                                    child: const _ColorDotsIcon(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (isVoiceListening)
                VoiceListeningBar(onStop: controller.toggleVoice),
            ],
          ),
        ),
      ),
    );
  }

  String _connectionLabel(RemoteSessionState state) {
    return switch (state) {
      RemoteConnecting() => 'Connecting...',
      RemoteConnected() => 'Connected',
      RemoteReconnecting() => 'Reconnecting...',
      RemoteDisconnected() => 'Disconnected',
    };
  }

  String _statusSubtitle(
    DeviceDescriptor target,
    RemoteSessionState state,
  ) {
    return '${target.displayName} • ${_connectionLabel(state)}';
  }

  Future<void> _showMicrophoneRationaleDialog(BuildContext context) async {
    _isMicDialogOpen = true;
    try {
      final openSettings = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Microphone access needed'),
          content: const Text(
            'Remora uses the microphone only when you tap Assistant to stream voice commands directly to your TV over local Wi-Fi.\n\n'
            'Enable Microphone permission in App Settings to use voice search.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
      if (mounted) {
        ref
            .read(remoteSessionProvider(widget.device).notifier)
            .clearCommandError();
      }
      if (openSettings == true) {
        await AppSettingsLauncher.openAppSettings();
      }
    } finally {
      _isMicDialogOpen = false;
      final disconnectMessage = _pendingDisconnectMessage;
      _pendingDisconnectMessage = null;
      if (disconnectMessage != null && context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(disconnectMessage)));
        context.go('/find-tvs');
      }
    }
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    DeviceDescriptor target,
  ) async {
    final newAlias = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDeviceDialog(
        deviceName: target.name,
        initialAlias: target.alias,
      ),
    );

    if (newAlias != null) {
      await ref
          .read(savedDevicesStoreProvider)
          .updateAlias(deviceId: target.id, alias: newAlias);
      ref.invalidate(savedDevicesProvider);
    }
  }

  void _showDiagnostics(
    BuildContext context,
    DeviceDescriptor target,
    RemoteSessionState state,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Device diagnostics'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Display name: ${target.displayName}'),
            Text('Device name: ${target.name}'),
            Text('Host: ${target.host}'),
            Text('Protocol: ${target.protocolId ?? 'Unknown'}'),
            Text('Status: ${_statusSubtitle(target, state)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

enum _RemoteMenuAction { rename, reconnect, diagnostics, forget }

class _ButtonRow extends StatelessWidget {
  const _ButtonRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: children,
    );
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner({
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_circle,
              size: 18,
              color: AppColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }
}

class _AssistantDotsIcon extends StatelessWidget {
  const _AssistantDotsIcon();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: AppColors.assistantBlue),
        SizedBox(width: 3),
        CircleAvatar(radius: 3.5, backgroundColor: AppColors.assistantRed),
        SizedBox(width: 3),
        CircleAvatar(radius: 3, backgroundColor: AppColors.assistantYellow),
        SizedBox(width: 3),
        CircleAvatar(radius: 2.5, backgroundColor: AppColors.assistantGreen),
      ],
    );
  }
}

class _ColorDotsIcon extends StatelessWidget {
  const _ColorDotsIcon();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: AppColors.dotRed),
        SizedBox(width: 5),
        CircleAvatar(radius: 4, backgroundColor: AppColors.dotYellow),
        SizedBox(width: 5),
        CircleAvatar(radius: 4, backgroundColor: AppColors.dotBlue),
      ],
    );
  }
}

class _RenameDeviceDialog extends StatefulWidget {
  const _RenameDeviceDialog({
    required this.deviceName,
    this.initialAlias,
  });

  final String deviceName;
  final String? initialAlias;

  @override
  State<_RenameDeviceDialog> createState() => _RenameDeviceDialogState();
}

class _RenameDeviceDialogState extends State<_RenameDeviceDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialAlias ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename device'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Nickname',
          hintText: widget.deviceName,
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
