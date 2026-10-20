import 'package:flutter/material.dart';

import 'generated/study_space_vector.dart';

/// The SVG is compiled to Dart ahead of time; no asset fetch or SVG parsing.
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
    drawStudySpaceVector(canvas, color);
  }

  @override
  bool shouldRepaint(_StudySpacePainter oldDelegate) =>
      oldDelegate.color != color;
}
