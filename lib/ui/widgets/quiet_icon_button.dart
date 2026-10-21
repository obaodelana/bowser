import 'package:flutter/material.dart';

import '../config/theme.dart';

class QuietIconButton extends StatelessWidget {
  const QuietIconButton({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    style: IconButton.styleFrom(
      minimumSize: const Size(40, 40),
      padding: const EdgeInsets.all(11),
      foregroundColor: ReadingPalette.of(context).muted,
      disabledForegroundColor: ReadingPalette.of(context).muted
          .withValues(alpha: .35),
      focusColor: ReadingPalette.focus.withValues(alpha: .2),
    ),
  );
}
