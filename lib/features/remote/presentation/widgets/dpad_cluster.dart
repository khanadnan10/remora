import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../devices/domain/device_models.dart';

/// Circular D-pad cluster with 4 distinct directional hit targets and center OK,
/// matching `design/remora_ui.png` and `DESIGN_SYSTEM.md`.
class DPadCluster extends StatelessWidget {
  const DPadCluster({
    super.key,
    required this.onKey,
    required this.isKeyEnabled,
  });

  final ValueChanged<RemoteKey> onKey;
  final bool Function(RemoteKey key) isKeyEnabled;

  @override
  Widget build(BuildContext context) {
    const double outerSize = 204;
    const double centerSize = 76;

    return SizedBox(
      width: outerSize,
      height: outerSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: outerSize,
            height: outerSize,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
          ),
          // Up
          Positioned(
            top: 6,
            child: _DirectionalButton(
              label: 'Up',
              icon: CupertinoIcons.chevron_up,
              enabled: isKeyEnabled(RemoteKey.up),
              onPressed: () => onKey(RemoteKey.up),
            ),
          ),
          // Down
          Positioned(
            bottom: 6,
            child: _DirectionalButton(
              label: 'Down',
              icon: CupertinoIcons.chevron_down,
              enabled: isKeyEnabled(RemoteKey.down),
              onPressed: () => onKey(RemoteKey.down),
            ),
          ),
          // Left
          Positioned(
            left: 6,
            child: _DirectionalButton(
              label: 'Left',
              icon: CupertinoIcons.chevron_left,
              enabled: isKeyEnabled(RemoteKey.left),
              onPressed: () => onKey(RemoteKey.left),
            ),
          ),
          // Right
          Positioned(
            right: 6,
            child: _DirectionalButton(
              label: 'Right',
              icon: CupertinoIcons.chevron_right,
              enabled: isKeyEnabled(RemoteKey.right),
              onPressed: () => onKey(RemoteKey.right),
            ),
          ),
          // Center OK
          Semantics(
            button: true,
            label: 'OK',
            enabled: isKeyEnabled(RemoteKey.ok),
            child: Material(
              color: AppColors.surfaceContainerHigh,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.outline, width: 1),
              ),
              child: InkWell(
                onTap: isKeyEnabled(RemoteKey.ok)
                    ? () => onKey(RemoteKey.ok)
                    : null,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: centerSize,
                  height: centerSize,
                  child: Center(
                    child: Text(
                      'OK',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isKeyEnabled(RemoteKey.ok)
                                ? AppColors.textPrimary
                                : AppColors.textSecondary
                                    .withValues(alpha: 0.4),
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DirectionalButton extends StatelessWidget {
  const _DirectionalButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: enabled ? label : '$label (unsupported)',
      child: Semantics(
        button: true,
        label: label,
        enabled: enabled,
        child: InkResponse(
          onTap: enabled ? onPressed : null,
          radius: 28,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              icon,
              size: 28,
              color: enabled
                  ? AppColors.textPrimary
                  : AppColors.textSecondary.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}
