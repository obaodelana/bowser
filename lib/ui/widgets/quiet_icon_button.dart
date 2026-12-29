// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// The quiet icon button: a shadcn [ShadIconButton] in its plain variant,
/// tinted from the scheme, wrapped in the Material tooltip every control in
/// the shell speaks (kept Material on purpose — its semantics wiring and
/// the tooltip-based test finders are load-bearing).
class QuietIconButton extends StatelessWidget {
  const QuietIconButton({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.size = 40,
    this.padding = const EdgeInsets.all(11),
  });
  final String label;

  /// The button's glyph — an [Icon] or an [AssetIcon], sized by the caller.
  final Widget icon;
  final VoidCallback? onPressed;

  /// The tap target's edge, and the padding around the glyph. The toolbar
  /// standard is a 40px target; denser rows pass a smaller one.
  final double size;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 500),
      child: ShadIconButton(
        icon: icon,
        onPressed: onPressed,
        enabled: onPressed != null,
        width: size,
        height: size,
        padding: padding,
        backgroundColor: Colors.transparent,
        hoverBackgroundColor: p.accent,
        pressedBackgroundColor: p.accent,
        foregroundColor: p.mutedForeground,
        hoverForegroundColor: p.mutedForeground,
      ),
    );
  }
}
