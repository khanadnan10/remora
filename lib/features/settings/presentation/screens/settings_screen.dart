import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../devices/domain/device_models.dart';
import '../../../discovery/presentation/widgets/add_ip_sheet.dart';
import '../../../discovery/presentation/widgets/troubleshooting_sheet.dart';

/// Settings screen housing manual IP connection, troubleshooting, and about/privacy.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onDeviceAdded,
  });

  final ValueChanged<DeviceDescriptor> onDeviceAdded;

  Future<void> _openAddIp(BuildContext context) async {
    final descriptor = await showModalBottomSheet<DeviceDescriptor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => const AddIpSheet(),
    );
    if (descriptor != null && context.mounted) {
      onDeviceAdded(descriptor);
    }
  }

  void _openTroubleshooting(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => const TroubleshootingSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
        children: [
          Text(
            'Settings',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          _SettingsTile(
            icon: CupertinoIcons.plus_circle,
            title: 'Add TV by IP',
            subtitle: 'Connect manually using a local IP address',
            onTap: () => _openAddIp(context),
          ),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: CupertinoIcons.wrench,
            title: 'Troubleshooting',
            subtitle: 'Connection tips for local Wi-Fi discovery',
            onTap: () => _openTroubleshooting(context),
          ),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: CupertinoIcons.info_circle,
            title: 'About & Privacy',
            subtitle: 'Local-only privacy, app version & licenses',
            onTap: () => context.push('/about'),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 24, color: AppColors.textPrimary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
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
