import 'package:flutter/material.dart';

import 'asset_icon.dart';

class StudySpaceIcon extends StatelessWidget {
  const StudySpaceIcon({super.key, required this.color, this.size = 18});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      AssetIcon('assets/icons/study_space.svg', color: color, size: size);
}
