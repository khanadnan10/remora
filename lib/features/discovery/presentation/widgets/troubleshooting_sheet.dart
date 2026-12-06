import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Concise local-network troubleshooting and privacy sheet per `PRD.md` &
/// `SECURITY_PRIVACY.md`.
class TroubleshootingSheet extends StatelessWidget {
  const TroubleshootingSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomPadding = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 28 + bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Troubleshooting & Privacy', style: textTheme.titleLarge),
          const SizedBox(height: 12),
          const _Bullet('Make sure your TV or streaming box is powered on.'),
          const _Bullet('Connect your phone and TV to the same Wi-Fi network.'),
          const _Bullet(
            'Enable Remote & Accessories / Network Remote Control on your TV if required.',
          ),
          const _Bullet(
            'Guest Wi-Fi, AP isolation, or VPNs can block local discovery.',
          ),
          const SizedBox(height: 16),
          Text('Local-only privacy', style: textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Remora operates strictly on your local Wi-Fi network with no cloud account, relay, or telemetry. Pairing credentials stay on your phone.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  ', style: TextStyle(color: AppColors.textSecondary)),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
