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
            IconButton(
              tooltip: 'Troubleshooting & privacy',
              onPressed: () => _openTroubleshooting(context),
              icon: const Icon(Icons.help_outline),
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(discoveryControllerProvider.notifier).startScan(),
              icon: const Icon(Icons.refresh),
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
                    onRetry: () => ref
                        .read(discoveryControllerProvider.notifier)
                        .startScan(),
                    onSelectDevice: (d) => _onDeviceSelected(context, d),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _openAddIp(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add IP'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: AppColors.outline),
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
    required this.onRetry,
    required this.onSelectDevice,
  });

  final DiscoveryState state;
  final List<SavedDevice> savedDevices;
  final VoidCallback onRetry;
  final ValueChanged<DeviceDescriptor> onSelectDevice;

  @override
  Widget build(BuildContext context) {
    final savedIds = {for (final s in savedDevices) s.id};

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
      return Center(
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
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry scan'),
            ),
          ],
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
          _DeviceCard(
            device: raw.copyWith(
              isPaired: raw.isPaired || savedIds.contains(raw.id),
            ),
            onTap: () => onSelectDevice(
              raw.copyWith(
                isPaired: raw.isPaired || savedIds.contains(raw.id),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    ];

    return ListView(children: items);
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.onTap,
  });

  final DeviceDescriptor device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = device.isProtocolSupported
        ? (device.isPaired ? '${device.host} • Paired' : device.host)
        : '${device.host} • Unsupported';

    return Card(
      child: InkWell(
        onTap: onTap,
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
                      device.name,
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
