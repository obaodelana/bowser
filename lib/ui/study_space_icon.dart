import 'package:flutter/material.dart';

/// The mockup's 24-unit, 1.5-stroke overlapping-square icon.
class StudySpaceIcon extends StatelessWidget {
  const StudySpaceIcon({super.key, required this.color, this.size = 18});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _StudySpacePainter(color)),
  );
}

class _StudySpacePainter extends CustomPainter {
  const _StudySpacePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(4, 7, 13, 13),
        const Radius.circular(2),
      ),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(8, 4)
        ..lineTo(18, 4)
        ..quadraticBezierTo(20, 4, 20, 6)
        ..lineTo(20, 16),
      paint,
    );
  }

  @override
  bool shouldRepaint(_StudySpacePainter oldDelegate) =>
      oldDelegate.color != color;
}
