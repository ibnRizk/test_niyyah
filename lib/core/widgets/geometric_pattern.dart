import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The faint eight-point star and rings behind hero cards.
class GeometricPattern extends StatelessWidget {
  const GeometricPattern({super.key, required this.color, this.size = 220});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _StarPainter(color)),
  );
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final c = size.center(Offset.zero);
    final side = size.width * 0.6;
    final square = Rect.fromCenter(center: c, width: side, height: side);

    canvas.drawRect(square, paint);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.pi / 4);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawRect(square, paint);
    canvas.restore();
    canvas.drawCircle(c, size.width * 0.18, paint);
    canvas.drawCircle(c, size.width * 0.42, paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
