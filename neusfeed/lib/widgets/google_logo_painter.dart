import 'package:flutter/material.dart';

class GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 3.2;
    final rect = Rect.fromCircle(center: center, radius: radius - 1.6);


    canvas.drawArc(
      rect,
      -2.4,
      1.8,
      false,
      Paint()
        ..color = const Color(0xFFEA4335)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    canvas.drawArc(
      rect,
      2.3,
      1.5,
      false,
      Paint()
        ..color = const Color(0xFFFBBC05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    canvas.drawArc(
      rect,
      0.7,
      1.6,
      false,
      Paint()
        ..color = const Color(0xFF34A853)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    final blue = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, -0.2, 0.9, false, blue);
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(size.width - 1.5, center.dy),
      blue,
    );
  }


  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
