import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/discovery_repository.dart';
import '../widgets/add_ip_sheet.dart';
import '../widgets/troubleshooting_sheet.dart';

/// Primary discovery screen matching `design/remora_ui.png` (Find TVs).
class FindTvsScreen extends ConsumerWidget {
  const FindTvsScreen({super.key});

  Future<void> _openAddIp(BuildContext context) async {
    final descriptor = await showModalBottomSheet<DeviceDescriptor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => const AddIpSheet(),
    );
    if (descriptor != null && context.mounted) {
      _onDeviceSelected(context, descriptor);
    }
  }

  void _openTroubleshooting(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => const TroubleshootingSheet(),
    );
  }

  Future<void> _openRenameSheet(
    BuildContext context,
    WidgetRef ref,
    DeviceDescriptor device,
  ) async {
    final textController = TextEditingController(text: device.alias ?? '');
    final newAlias = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (context) {
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Set device nickname',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                device.name,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Nickname',
                  hintText: device.name,
                ),
                onSubmitted: (value) => Navigator.of(context).pop(value),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(textController.text),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    textController.dispose();

    if (newAlias != null) {
      await ref
          .read(savedDevicesStoreProvider)
          .updateAlias(deviceId: device.id, alias: newAlias);
      ref.invalidate(savedDevicesProvider);
    }
  }

  void _onDeviceSelected(BuildContext context, DeviceDescriptor device) {
    if (!device.isProtocolSupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${device.name} was found, but its control protocol is not supported yet.',
          ),
        ),
      );
      return;
    }

    if (device.isPaired) {
      context.push('/remote', extra: device);
    } else {
      context.push('/pairing', extra: device);
    }
  }

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Remora?'),
        content: const Text('Do you want to close the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discoveryState = ref.watch(discoveryControllerProvider);
    final savedDevicesAsync = ref.watch(savedDevicesProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: const Icon(Icons.wifi),
          title: const Text('Find TVs'),
          actions: [
            PopupMenuButton<_FindTvsMenuAction>(
              tooltip: 'More options',
              onSelected: (action) {
                switch (action) {
                  case _FindTvsMenuAction.addIp:
                    _openAddIp(context);
                  case _FindTvsMenuAction.troubleshooting:
                    _openTroubleshooting(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _FindTvsMenuAction.addIp,
                  child: Text('Add TV by IP'),
                ),
                PopupMenuItem(
                  value: _FindTvsMenuAction.troubleshooting,
                  child: Text('Troubleshooting & privacy'),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusHeader(state: discoveryState),
                const SizedBox(height: 16),
                Expanded(
                  child: _DeviceListBody(
                    state: discoveryState,
                    savedDevices: savedDevicesAsync.valueOrNull ?? const [],
                    onRefresh: () => ref
                        .read(discoveryControllerProvider.notifier)
                        .startScan(),
                    onAddIp: () => _openAddIp(context),
                    onSelectDevice: (d) => _onDeviceSelected(context, d),
                    onLongPressDevice: (d) {
                      if (d.isPaired) {
                        _openRenameSheet(context, ref, d);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _FindTvsMenuAction { addIp, troubleshooting }

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.state});

  final DiscoveryState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return switch (state) {
      DiscoveryScanning() => Column(
          children: [
            Text(
              'Scanning for Android TVs...',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            const LinearProgressIndicator(minHeight: 2),
          ],
        ),
      DiscoveryResults(:final devices) => Text(
          '${devices.length} device${devices.length == 1 ? '' : 's'} found on Wi-Fi',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      DiscoveryEmpty() => Text(
          'No compatible TVs found on this Wi-Fi network.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      DiscoveryError(:final failure) => Text(
          failure.userMessage,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
        ),
    };
  }
}

class _DeviceListBody extends StatelessWidget {
  const _DeviceListBody({
    required this.state,
    required this.savedDevices,
    required this.onRefresh,
    required this.onAddIp,
    required this.onSelectDevice,
    required this.onLongPressDevice,
  });

  final DiscoveryState state;
  final List<SavedDevice> savedDevices;
  final Future<void> Function() onRefresh;
  final VoidCallback onAddIp;
  final ValueChanged<DeviceDescriptor> onSelectDevice;
  final ValueChanged<DeviceDescriptor> onLongPressDevice;

  @override
  Widget build(BuildContext context) {
    final savedById = {for (final s in savedDevices) s.id: s};

    final discovered = switch (state) {
      DiscoveryScanning(:final devices) => devices,
      DiscoveryResults(:final devices) => devices,
      DiscoveryEmpty() || DiscoveryError() => const <DeviceDescriptor>[],
    };

    final discoveredIds = {for (final d in discovered) d.id};
    final offlineSaved = savedDevices
        .where((s) => !discoveredIds.contains(s.id))
        .map((s) => s.toDescriptor(isPaired: true))
        .toList();

    if (discovered.isEmpty &&
        offlineSaved.isEmpty &&
        (state is DiscoveryEmpty || state is DiscoveryError)) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: Colors.transparent,
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.tv_off_outlined,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Make sure your phone and TV are on the same Wi-Fi network.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry scan'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onAddIp,
                      child: const Text('Add TV by IP'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final items = <Widget>[
      if (offlineSaved.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Saved TVs',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ),
        for (final saved in offlineSaved) ...[
          _DeviceCard(
            device: saved,
            onTap: () => onSelectDevice(saved),
            onLongPress: () => onLongPressDevice(saved),
          ),
          const SizedBox(height: 10),
        ],
        if (discovered.isNotEmpty) const SizedBox(height: 6),
      ],
      if (discovered.isNotEmpty) ...[
        if (offlineSaved.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Nearby TVs',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
        for (final raw in discovered) ...[
          () {
            final saved = savedById[raw.id];
            final resolved = raw.copyWith(
              isPaired: raw.isPaired || saved != null,
              alias: saved?.alias ?? raw.alias,
            );
            return _DeviceCard(
              device: resolved,
              onTap: () => onSelectDevice(resolved),
              onLongPress: () => onLongPressDevice(resolved),
            );
          }(),
          const SizedBox(height: 10),
        ],
      ],
    ];

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: Colors.transparent,
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: items,
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.onTap,
    this.onLongPress,
  });

  final DeviceDescriptor device;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = device.isProtocolSupported
        ? (device.isPaired ? '${device.host} • Paired' : device.host)
        : '${device.host} • Unsupported';

    return Card(
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.tv, size: 28, color: AppColors.textPrimary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.displayName,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: device.isProtocolSupported
                            ? AppColors.textSecondary
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
