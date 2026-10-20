// GENERATED from assets/icons/study_space.svg. Do not edit by hand.
// Regenerate: python3 tool/generate_study_space_icon.py
import 'package:flutter/material.dart';

void drawStudySpaceVector(Canvas canvas, Color color) {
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
  final path = Path()
    ..moveTo(8, 4)
    ..lineTo(18, 4)
    ..quadraticBezierTo(20, 4, 20, 6)
    ..lineTo(20, 16);
  canvas.drawPath(path, paint);
}
