import 'package:flutter/material.dart';

/// Vector-accurate Netflix wordmark matching `design/remora_ui.png`.
class NetflixLogo extends StatelessWidget {
  const NetflixLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      'NETFLIX',
      style: TextStyle(
        color: Color(0xFFE50914),
        fontWeight: FontWeight.w900,
        fontSize: 13,
        letterSpacing: 0.8,
      ),
    );
  }
}

/// Vector-accurate YouTube rounded-rectangle play badge matching
/// `design/remora_ui.png`.
class YouTubeLogo extends StatelessWidget {
  const YouTubeLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(34, 24),
      painter: _YouTubeLogoPainter(),
    );
  }
}

class _YouTubeLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFFF0000);
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, bgPaint);

    final playPaint = Paint()..color = Colors.white;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final path = Path()
      ..moveTo(cx - 4, cy - 5.5)
      ..lineTo(cx + 6, cy)
      ..lineTo(cx - 4, cy + 5.5)
      ..close();
    canvas.drawPath(path, playPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Vector-accurate Prime Video wordmark with smile arrow matching
/// `design/remora_ui.png`.
class PrimeVideoLogo extends StatelessWidget {
  const PrimeVideoLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'prime',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            height: 0.95,
            letterSpacing: 0.2,
          ),
        ),
        const Text(
          'video',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            height: 0.95,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 1.5),
        CustomPaint(
          size: const Size(34, 6),
          painter: _PrimeSmilePainter(),
        ),
      ],
    );
  }
}

class _PrimeSmilePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(2, 1)
      ..quadraticBezierTo(
          size.width * 0.5, size.height + 1.5, size.width - 3, 1.5);
    canvas.drawPath(path, paint);

    // Arrowhead on the right
    final arrow = Path()
      ..moveTo(size.width - 6, 0.5)
      ..lineTo(size.width - 2.5, 1.5)
      ..lineTo(size.width - 4.5, 4.5);
    canvas.drawPath(arrow, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
