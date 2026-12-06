import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Animated bottom indicator shown only while microphone voice streaming
/// is active, giving clear visual feedback that Remora is listening.
class VoiceListeningBar extends StatefulWidget {
  const VoiceListeningBar({
    super.key,
    required this.onStop,
  });

  final VoidCallback onStop;

  @override
  State<VoiceListeningBar> createState() => _VoiceListeningBarState();
}

class _VoiceListeningBarState extends State<VoiceListeningBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final shift = (_controller.value * 2) - 1;
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            border: const Border(
              top: BorderSide(color: AppColors.outline, width: 0.5),
            ),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + shift, 0),
              end: Alignment(1.5 + shift, 0),
              colors: [
                AppColors.assistantBlue.withValues(alpha: 0.16),
                AppColors.assistantRed.withValues(alpha: 0.14),
                AppColors.assistantYellow.withValues(alpha: 0.12),
                AppColors.assistantGreen.withValues(alpha: 0.16),
              ],
            ),
          ),
          child: child,
        );
      },
      child: SafeArea(
        top: false,
        child: InkWell(
          onTap: widget.onStop,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const _PulsingMicIcon(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Listening... Speak into your phone',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onStop,
                  child: const Text('Stop'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PulsingMicIcon extends StatefulWidget {
  const _PulsingMicIcon();

  @override
  State<_PulsingMicIcon> createState() => _PulsingMicIconState();
}

class _PulsingMicIconState extends State<_PulsingMicIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.92, end: 1.16).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: const Icon(
        CupertinoIcons.mic,
        color: AppColors.primary,
        size: 24,
      ),
    );
  }
}
