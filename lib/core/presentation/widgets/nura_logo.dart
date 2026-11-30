import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Minimalist Nura emblem: open emerald progress arc, luminous accent dot,
/// and soft inner balance curve. Crisp vector painting at any resolution.
class NuraLogo extends StatelessWidget {
  final double size;
  final Color? color;

  const NuraLogo({super.key, this.size = 40, this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = color ?? Theme.of(context).colorScheme.primary;
    final secondary = isDark
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF34D399);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _NuraLogoPainter(primary: primary, secondary: secondary),
      ),
    );
  }
}

class _NuraLogoPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  const _NuraLogoPainter({required this.primary, required this.secondary});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final half = size.shortestSide / 2;

    final outerRadius = half * 0.74;
    final outerStroke = half * 0.22;
    const startAngle = -0.16;
    const sweepAngle = 2 * math.pi - 0.80;

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerStroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        colors: [secondary, primary, primary, secondary],
        stops: const [0.0, 0.35, 0.78, 1.0],
      ).createShader(outerRect);
    canvas.drawArc(outerRect, startAngle, sweepAngle, false, outerPaint);

    // Inner balance arc
    final innerRadius = half * 0.40;
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = half * 0.15
      ..strokeCap = StrokeCap.round
      ..color = primary.withValues(alpha: 0.30);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerRadius),
      0.55,
      math.pi - 0.20,
      false,
      innerPaint,
    );

    // Luminous accent dot in top-right opening
    const dotAngle = -0.56;
    final dotCenter = Offset(
      center.dx + outerRadius * math.cos(dotAngle),
      center.dy + outerRadius * math.sin(dotAngle),
    );
    canvas.drawCircle(
      dotCenter,
      half * 0.135,
      Paint()..color = secondary,
    );
  }

  @override
  bool shouldRepaint(covariant _NuraLogoPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}
