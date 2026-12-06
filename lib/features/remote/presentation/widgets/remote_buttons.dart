import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Standard pill or circular remote button with >= 48dp touch target,
/// Tooltip, and Semantics label.
class RemotePillButton extends StatelessWidget {
  const RemotePillButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.child,
    this.width = 76,
    this.height = 48,
    this.isCircular = false,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;
  final Widget? child;
  final double width;
  final double height;
  final bool isCircular;

  @override
  Widget build(BuildContext context) {
    final shape = isCircular
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(24));

    return Tooltip(
      message: enabled ? label : '$label (unsupported)',
      child: Semantics(
        button: true,
        label: label,
        enabled: enabled,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.35,
          child: Material(
            color: AppColors.surfaceContainer,
            shape: shape,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              customBorder: shape,
              child: SizedBox(
                width: isCircular ? 56 : width,
                height: isCircular ? 56 : height,
                child: Center(
                  child: child ??
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Vertical rocker pill for Volume (+/-) or Channel (+/-).
class RemoteRockerPill extends StatelessWidget {
  const RemoteRockerPill({
    super.key,
    required this.title,
    required this.upLabel,
    required this.downLabel,
    required this.upEnabled,
    required this.downEnabled,
    required this.onUp,
    required this.onDown,
  });

  final String title;
  final String upLabel;
  final String downLabel;
  final bool upEnabled;
  final bool downEnabled;
  final VoidCallback onUp;
  final VoidCallback onDown;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: upEnabled ? upLabel : '$upLabel (unsupported)',
            child: Semantics(
              button: true,
              label: upLabel,
              enabled: upEnabled,
              child: InkWell(
                onTap: upEnabled ? onUp : null,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(32)),
                child: SizedBox(
                  width: 64,
                  height: 48,
                  child: Icon(
                    CupertinoIcons.plus,
                    color: upEnabled
                        ? AppColors.textPrimary
                        : AppColors.textSecondary.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Tooltip(
            message: downEnabled ? downLabel : '$downLabel (unsupported)',
            child: Semantics(
              button: true,
              label: downLabel,
              enabled: downEnabled,
              child: InkWell(
                onTap: downEnabled ? onDown : null,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(32)),
                child: SizedBox(
                  width: 64,
                  height: 48,
                  child: Icon(
                    CupertinoIcons.minus,
                    color: downEnabled
                        ? AppColors.textPrimary
                        : AppColors.textSecondary.withValues(alpha: 0.35),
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
