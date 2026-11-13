import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

String shortcutModifier(BuildContext context) =>
    switch (Theme.of(context).platform) {
      TargetPlatform.macOS || TargetPlatform.iOS => '⌘',
      _ => 'Ctrl',
    };

class ShortcutHint extends StatelessWidget {
  const ShortcutHint(this.label, {super.key, this.bordered = false});
  final String label;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Container(
      padding: bordered
          ? const EdgeInsets.symmetric(horizontal: 5, vertical: 3)
          : EdgeInsets.zero,
      decoration: bordered
          ? BoxDecoration(
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(3),
              color: p.accent.withValues(alpha: .4),
            )
          : null,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Chrome',
          fontSize: 10,
          color: p.mutedForeground,
        ),
      ),
    );
  }
}
