import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/discovery_repository.dart';
import '../widgets/add_ip_sheet.dart';
import '../widgets/pull_to_refresh_bar.dart';
import '../widgets/troubleshooting_sheet.dart';

/// Primary discovery screen matching `design/remora_ui.png` (Find TVs).
class FindTvsScreen extends ConsumerStatefulWidget {
  const FindTvsScreen({super.key});

  @override
  ConsumerState<FindTvsScreen> createState() => _FindTvsScreenState();
}

class _FindTvsScreenState extends ConsumerState<FindTvsScreen> {
  static const double _maxPullDistance = 100;
  static const double _refreshThreshold = 0.40;
  static const Duration _statusHideDelay = Duration(seconds: 5);

  double _pullOffset = 0;
  bool _showStatusMessage = true;
  Timer? _statusTimer;

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  void _scheduleStatusHide() {
    _statusTimer?.cancel();
    _statusTimer = Timer(_statusHideDelay, () {
      if (mounted) {
        setState(() => _showStatusMessage = false);
      }
    });
  }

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
    final newAlias = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _RenameDeviceSheet(
        deviceName: device.name,
        initialAlias: device.alias,
      ),
    );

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

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is OverscrollNotification &&
        notification.overscroll < 0 &&
        notification.dragDetails != null) {
      _updatePull(_pullOffset - notification.overscroll);
    } else if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        notification.metrics.pixels < 0) {
      _updatePull(-notification.metrics.pixels);
    } else if (notification is ScrollEndNotification) {
      _onPullRelease();
    }
    return false;
  }

  void _updatePull(double nextOffset) {
    final clamped = nextOffset.clamp(0.0, _maxPullDistance);
    if (clamped != _pullOffset) {
      setState(() => _pullOffset = clamped);
    }
  }

  void _onPullRelease() {
    final progress = (_pullOffset / _maxPullDistance).clamp(0.0, 1.0);
    final shouldRefresh = progress >= _refreshThreshold;
    if (_pullOffset != 0) {
      setState(() => _pullOffset = 0);
    }
    if (shouldRefresh) {
      unawaited(
        Future.microtask(
          () => ref.read(discoveryControllerProvider.notifier).startScan(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DiscoveryState>(discoveryControllerProvider, (previous, next) {
      if (next is DiscoveryScanning) {
        _statusTimer?.cancel();
        if (!_showStatusMessage) {
          setState(() => _showStatusMessage = true);
        }
      } else if (next is DiscoveryEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('No TVs found nearby. Pull down to scan again.'),
              ),
            );
        }
      } else if (next is DiscoveryResults || next is DiscoveryError) {
        if (!_showStatusMessage) {
          setState(() => _showStatusMessage = true);
        }
        _scheduleStatusHide();
      }
    });

    final discoveryState = ref.watch(discoveryControllerProvider);
    final savedDevicesAsync = ref.watch(savedDevicesProvider);
    final pullProgress = (_pullOffset / _maxPullDistance).clamp(0.0, 1.0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit(context);
        }
      },
      child: Scaffold(
        floatingActionButton: Material(
          color: AppColors.surfaceContainer,
          shape: const CircleBorder(),
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 56,
            height: 56,
            child: PopupMenuButton<_FindTvsMenuAction>(
              tooltip: 'More options',
              icon: const Icon(CupertinoIcons.ellipsis),
              onSelected: (action) {
                switch (action) {
                  case _FindTvsMenuAction.addIp:
                    _openAddIp(context);
                  case _FindTvsMenuAction.troubleshooting:
                    _openTroubleshooting(context);
                  case _FindTvsMenuAction.about:
                    context.push('/about');
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: _FindTvsMenuAction.addIp,
                  child: Text('Add TV by IP'),
                ),
                PopupMenuItem(
                  value: _FindTvsMenuAction.troubleshooting,
                  child: Text('Troubleshooting'),
                ),
                PopupMenuItem(
                  value: _FindTvsMenuAction.about,
                  child: Text('About & Privacy'),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusHeader(
                  state: discoveryState,
                  pullProgress: pullProgress,
                  showStatusMessage: _showStatusMessage,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Listener(
                      onPointerUp: (_) => _onPullRelease(),
                      onPointerCancel: (_) => _onPullRelease(),
                      child: NotificationListener<ScrollNotification>(
                        onNotification: _onScrollNotification,
                        child: _DeviceListBody(
                          state: discoveryState,
                          savedDevices:
                              savedDevicesAsync.valueOrNull ?? const [],
                          onRefresh: () => ref
                              .read(discoveryControllerProvider.notifier)
                              .startScan(),
                          onSelectDevice: (d) => _onDeviceSelected(context, d),
                          onLongPressDevice: (d) {
                            if (d.isPaired) {
                              _openRenameSheet(context, ref, d);
                            }
                          },
                          onForgetDevice: (d) async {
                            await ref
                                .read(savedDevicesStoreProvider)
                                .forget(d.id);
                            ref.invalidate(savedDevicesProvider);
                            await ref.read(savedDevicesProvider.future);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text('Removed ${d.displayName}'),
                                  ),
                                );
                            }
                          },
                        ),
                      ),
                    ),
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

enum _FindTvsMenuAction { addIp, troubleshooting, about }

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({
    required this.state,
    required this.pullProgress,
    required this.showStatusMessage,
  });

  final DiscoveryState state;
  final double pullProgress;
  final bool showStatusMessage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isScanning = state is DiscoveryScanning;

    if (isScanning || pullProgress > 0.01) {
      return PullToRefreshBar(
        isScanning: isScanning,
        pullProgress: pullProgress,
      );
    }

    final isAutoHideable = state is DiscoveryResults || state is DiscoveryError;

    final Widget? messageWidget = switch (state) {
      DiscoveryScanning() || DiscoveryEmpty() => null,
      DiscoveryResults(:final devices) => Text(
          '${devices.length} device${devices.length == 1 ? '' : 's'} found on Wi-Fi',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      DiscoveryError(:final failure) => Text(
          failure.userMessage,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
        ),
    };

    if (messageWidget == null) {
      return const SizedBox.shrink();
    }

    final visible = !isAutoHideable || showStatusMessage;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 280),
          child:
              visible ? messageWidget : const SizedBox(width: double.infinity),
        ),
      ),
    );
  }
}

class _DeviceListBody extends StatelessWidget {
  const _DeviceListBody({
    required this.state,
    required this.savedDevices,
    required this.onRefresh,
    required this.onSelectDevice,
    required this.onLongPressDevice,
    required this.onForgetDevice,
  });

  final DiscoveryState state;
  final List<SavedDevice> savedDevices;
  final Future<void> Function() onRefresh;
  final ValueChanged<DeviceDescriptor> onSelectDevice;
  final ValueChanged<DeviceDescriptor> onLongPressDevice;
  final Future<void> Function(DeviceDescriptor) onForgetDevice;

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

    if (discovered.isEmpty && offlineSaved.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: state is DiscoveryScanning
                  ? const _EmptyScanningShimmer()
                  : _EmptyNoDevicesView(onScan: onRefresh),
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
          _DismissibleDeviceCard(
            device: saved,
            onTap: () => onSelectDevice(saved),
            onLongPress: () => onLongPressDevice(saved),
            onForget: () => onForgetDevice(saved),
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
            if (resolved.isPaired) {
              return _DismissibleDeviceCard(
                device: resolved,
                onTap: () => onSelectDevice(resolved),
                onLongPress: () => onLongPressDevice(resolved),
                onForget: () => onForgetDevice(resolved),
              );
            }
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

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      children: items,
    );
  }
}

class _EmptyNoDevicesView extends StatelessWidget {
  const _EmptyNoDevicesView({required this.onScan});

  final Future<void> Function() onScan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            CupertinoIcons.tv,
            size: 72,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            'No TVs found yet',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Make sure your phone and TV are\non the same Wi-Fi network.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onScan,
            icon: const Icon(CupertinoIcons.refresh),
            label: const Text('Scan'),
          ),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TipRow(
                      icon: CupertinoIcons.power,
                      text: 'TV or streaming box is powered on',
                    ),
                    SizedBox(height: 10),
                    _TipRow(
                      icon: CupertinoIcons.wifi,
                      text: 'Same Wi-Fi (no VPN or guest network)',
                    ),
                    SizedBox(height: 10),
                    _TipRow(
                      icon: CupertinoIcons.tv,
                      text: 'Supports Android TV & Google TV',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ),
      ],
    );
  }
}

class _EmptyScanningShimmer extends StatefulWidget {
  const _EmptyScanningShimmer();

  @override
  State<_EmptyScanningShimmer> createState() => _EmptyScanningShimmerState();
}

class _EmptyScanningShimmerState extends State<_EmptyScanningShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final slide = _controller.value * 2 - 0.5;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(slide - 0.6, 0),
            end: Alignment(slide + 0.6, 0),
            colors: const [
              AppColors.textSecondary,
              AppColors.textPrimary,
              AppColors.textSecondary,
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: child,
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            CupertinoIcons.tv,
            size: 72,
            color: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            'Scanning for devices...',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Looking for TVs on your Wi-Fi network',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _DismissibleDeviceCard extends StatelessWidget {
  const _DismissibleDeviceCard({
    required this.device,
    required this.onTap,
    required this.onLongPress,
    required this.onForget,
  });

  final DeviceDescriptor device;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final Future<void> Function() onForget;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('saved-${device.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onForget(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          CupertinoIcons.trash,
          color: AppColors.textPrimary,
        ),
      ),
      child: _DeviceCard(
        device: device,
        onTap: onTap,
        onLongPress: onLongPress,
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
              const Icon(
                CupertinoIcons.tv,
                size: 28,
                color: AppColors.textPrimary,
              ),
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
                CupertinoIcons.chevron_right,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RenameDeviceSheet extends StatefulWidget {
  const _RenameDeviceSheet({
    required this.deviceName,
    this.initialAlias,
  });

  final String deviceName;
  final String? initialAlias;

  @override
  State<_RenameDeviceSheet> createState() => _RenameDeviceSheetState();
}

class _RenameDeviceSheetState extends State<_RenameDeviceSheet> {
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
    final bottomPadding = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPadding),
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
            widget.deviceName,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Nickname',
              hintText: widget.deviceName,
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
                onPressed: () => Navigator.of(context).pop(_controller.text),
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
