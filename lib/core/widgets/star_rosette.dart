import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Line art in the spirit of the logo: an eight-point star, its rings and a
/// circle of dots. [dots] (0–1) reveals the dots one by one.
class StarRosette extends StatelessWidget {
  const StarRosette({
    super.key,
    required this.size,
    required this.color,
    this.dotColor,
    this.rotation = 0,
    this.dots = 1,
    this.strokeWidth = 1.2,
  });

  final double size;
  final Color color;
  final Color? dotColor;
  final double rotation;
  final double dots;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _RosettePainter(
          color: color,
          dotColor: dotColor ?? color,
          rotation: rotation,
          dots: dots,
          strokeWidth: strokeWidth,
        ),
      ),
    ),
  );
}

class _RosettePainter extends CustomPainter {
  _RosettePainter({
    required this.color,
    required this.dotColor,
    required this.rotation,
    required this.dots,
    required this.strokeWidth,
  });

  final Color color;
  final Color dotColor;
  final double rotation;
  final double dots;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(c, r * 0.98, line);
    canvas.drawCircle(c, r * 0.62, line);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rotation);
    // Two squares make the eight-point star.
    final side = r * 1.32;
    final square = Rect.fromCenter(
      center: Offset.zero,
      width: side,
      height: side,
    );
    canvas.drawRect(square, line);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(square, line);
    // A sixteen-point star between the rings.
    final star = Path();
    for (var i = 0; i <= 16; i++) {
      final a = i * math.pi / 8;
      final rad = i.isEven ? r * 0.96 : r * 0.7;
      final p = Offset(math.cos(a) * rad, math.sin(a) * rad);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star, line..color = color.withValues(alpha: color.a * 0.6));
    canvas.restore();

    // The circle of dots, revealed clockwise from the bottom.
    const count = 48;
    final shown = (count * dots.clamp(0, 1)).round();
    final dot = Paint()..color = dotColor;
    for (var i = 0; i < shown; i++) {
      final a = math.pi / 2 + i * 2 * math.pi / count;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.8,
        strokeWidth * 1.4,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_RosettePainter old) =>
      old.rotation != rotation ||
      old.dots != dots ||
      old.color != color ||
      old.dotColor != dotColor;
}
