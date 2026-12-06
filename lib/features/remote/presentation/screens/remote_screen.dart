import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/remote_session_state.dart';
import '../widgets/dpad_cluster.dart';
import '../widgets/remote_buttons.dart';

/// Physical-remote-inspired control screen matching `design/remora_ui.png`
/// and `DESIGN_SYSTEM.md`.
class RemoteScreen extends ConsumerWidget {
  const RemoteScreen({
    super.key,
    required this.device,
  });

  final DeviceDescriptor device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<RemoteSessionState>(
      remoteSessionProvider(device),
      (previous, next) {
        if (next is RemoteDisconnected && context.mounted) {
          final message =
              next.failure?.userMessage ?? 'Disconnected from ${device.name}.';
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
          context.go('/find-tvs');
        }
      },
    );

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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Remote'),
            Text(
              _statusSubtitle(sessionState),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: isConnected
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
            ),
          ],
        ),
        actions: [
          if (capabilities.supportsKey(RemoteKey.power))
            IconButton(
              tooltip: 'Power',
              onPressed: keyEnabled(RemoteKey.power)
                  ? () => pressKey(RemoteKey.power)
                  : null,
              icon: const Icon(Icons.power_settings_new),
            ),
          PopupMenuButton<_RemoteMenuAction>(
            tooltip: 'Connection options',
            onSelected: (action) async {
              switch (action) {
                case _RemoteMenuAction.reconnect:
                  await controller.connect();
                case _RemoteMenuAction.diagnostics:
                  if (context.mounted) {
                    _showDiagnostics(context, device, sessionState);
                  }
                case _RemoteMenuAction.forget:
                  await ref.read(savedDevicesStoreProvider).forget(device.id);
                  ref.invalidate(savedDevicesProvider);
                  if (context.mounted) {
                    context.go('/find-tvs');
                  }
              }
            },
            itemBuilder: (_) => const [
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
                                    Icons.power_settings_new,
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
                                  child: const Icon(Icons.volume_off),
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
                                  child: const Icon(Icons.arrow_back),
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
                                          Icons.mic,
                                          color: AppColors.primary,
                                        )
                                      : const _AssistantDotsIcon(),
                                ),
                                RemotePillButton(
                                  label: 'Menu',
                                  isCircular: true,
                                  enabled: keyEnabled(RemoteKey.menu),
                                  onPressed: () => pressKey(RemoteKey.menu),
                                  child: const Icon(Icons.menu),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Group 5: VOL / Home / CH
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                RemoteRockerPill(
                                  title: 'VOL',
                                  upLabel: 'Volume Up',
                                  downLabel: 'Volume Down',
                                  upEnabled: keyEnabled(RemoteKey.volumeUp),
                                  downEnabled: keyEnabled(RemoteKey.volumeDown),
                                  onUp: () => pressKey(RemoteKey.volumeUp),
                                  onDown: () => pressKey(RemoteKey.volumeDown),
                                ),
                                RemotePillButton(
                                  label: 'Home',
                                  isCircular: true,
                                  enabled: keyEnabled(RemoteKey.home),
                                  onPressed: () => pressKey(RemoteKey.home),
                                  child: const Icon(Icons.home),
                                ),
                                RemoteRockerPill(
                                  title: 'CH',
                                  upLabel: 'Channel Up',
                                  downLabel: 'Channel Down',
                                  upEnabled: keyEnabled(RemoteKey.channelUp),
                                  downEnabled:
                                      keyEnabled(RemoteKey.channelDown),
                                  onUp: () => pressKey(RemoteKey.channelUp),
                                  onDown: () => pressKey(RemoteKey.channelDown),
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
                                  child: const Text(
                                    'NETFLIX',
                                    style: TextStyle(
                                      color: AppColors.error,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                RemotePillButton(
                                  label: 'YouTube',
                                  width: 88,
                                  enabled: appEnabled(RemoteAppIds.youtube),
                                  onPressed: () => controller
                                      .launchApp(RemoteAppIds.youtube),
                                  child: const Icon(
                                    Icons.play_arrow,
                                    color: AppColors.error,
                                    size: 26,
                                  ),
                                ),
                                RemotePillButton(
                                  label: 'Prime Video',
                                  width: 88,
                                  enabled: appEnabled(RemoteAppIds.primeVideo),
                                  onPressed: () => controller
                                      .launchApp(RemoteAppIds.primeVideo),
                                  child: const Text(
                                    'prime\nvideo',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.05,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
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
                                  child: const Icon(Icons.volume_off),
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
          ],
        ),
      ),
    );
  }

  String _statusSubtitle(RemoteSessionState state) {
    return switch (state) {
      RemoteConnecting() => '${device.name} • Connecting...',
      RemoteConnected() => '${device.name} • Connected',
      RemoteReconnecting() => '${device.name} • Reconnecting...',
      RemoteDisconnected() => '${device.name} • Disconnected',
    };
  }

  void _showDiagnostics(
    BuildContext context,
    DeviceDescriptor device,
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
            Text('Name: ${device.name}'),
            Text('Host: ${device.host}'),
            Text('Protocol: ${device.protocolId ?? 'Unknown'}'),
            Text('Status: ${_statusSubtitle(state)}'),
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

enum _RemoteMenuAction { reconnect, diagnostics, forget }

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
            const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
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
