import 'package:flutter/material.dart';

/// Center-expanding pull-to-refresh bar that smoothly animates to full width
/// from the last pulled progress before showing [LinearProgressIndicator].
class PullToRefreshBar extends StatefulWidget {
  const PullToRefreshBar({
    super.key,
    required this.isScanning,
    required this.pullProgress,
  });

  final bool isScanning;
  final double pullProgress;

  @override
  State<PullToRefreshBar> createState() => _PullToRefreshBarState();
}

class _PullToRefreshBarState extends State<PullToRefreshBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expandController;
  double _startWidth = 0;
  double _lastPullProgress = 0;

  @override
  void initState() {
    super.initState();
    _lastPullProgress = widget.pullProgress.clamp(0.0, 1.0);
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {});
        }
      });

    if (widget.isScanning) {
      // Initial scan starts full-width; only pull-triggered scans expand from pullProgress.
      _startWidth = _lastPullProgress > 0.01 ? _lastPullProgress : 1.0;
      if (_startWidth < 1.0) {
        _expandController.forward(from: 0);
      } else {
        _expandController.value = 1.0;
      }
    }
  }

  @override
  void didUpdateWidget(covariant PullToRefreshBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isScanning) {
      _lastPullProgress = widget.pullProgress.clamp(0.0, 1.0);
      _expandController.reset();
    } else if (!oldWidget.isScanning && widget.isScanning) {
      _startWidth = _lastPullProgress > 0.01 ? _lastPullProgress : 1.0;
      if (_startWidth < 1.0) {
        _expandController.forward(from: 0);
      } else {
        _expandController.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isScanning) {
      if (_expandController.isAnimating) {
        return AnimatedBuilder(
          animation: _expandController,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_expandController.value);
            final widthFactor = _startWidth + (1.0 - _startWidth) * t;
            return SizedBox(
              height: 2,
              width: double.infinity,
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: widthFactor.clamp(0.0, 1.0),
                  child: Container(
                    height: 2,
                    color: const Color(0xFF6EA8FE),
                  ),
                ),
              ),
            );
          },
        );
      }
      return const LinearProgressIndicator(minHeight: 2);
    }

    if (widget.pullProgress <= 0.01) {
      return const SizedBox(height: 2);
    }

    return SizedBox(
      height: 2,
      width: double.infinity,
      child: Center(
        child: FractionallySizedBox(
          widthFactor: widget.pullProgress.clamp(0.0, 1.0),
          child: Container(
            height: 2,
            color: const Color(0xFF6EA8FE),
          ),
        ),
      ),
    );
  }
}
