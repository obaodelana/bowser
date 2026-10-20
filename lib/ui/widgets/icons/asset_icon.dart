import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shared decorative SVG. The containing control supplies its accessible name.
class AssetIcon extends StatelessWidget {
  const AssetIcon(this.asset, {super.key, required this.color, this.size = 18});
  final String asset;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
