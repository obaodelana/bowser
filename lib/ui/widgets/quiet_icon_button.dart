import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../config/theme.dart';

/// The quiet icon button: a shadcn [ShadIconButton] in its ghost variant,
/// tinted from the reading palette, wrapped in the Material tooltip that
/// every other control in the shell still speaks.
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
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 500),
      child: ShadIconButton(
        icon: Icon(icon, size: 16),
        onPressed: onPressed,
        enabled: onPressed != null,
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(11),
        backgroundColor: Colors.transparent,
        hoverBackgroundColor: p.active,
        pressedBackgroundColor: p.active,
        foregroundColor: p.muted,
        hoverForegroundColor: p.muted,
      ),
    );
  }
}
