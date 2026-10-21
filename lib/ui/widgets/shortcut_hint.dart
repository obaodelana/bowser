import 'package:flutter/material.dart';

import '../config/theme.dart';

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
    final p = ReadingPalette.of(context);
    return Container(
      padding: bordered
          ? const EdgeInsets.symmetric(horizontal: 5, vertical: 3)
          : EdgeInsets.zero,
      decoration: bordered
          ? BoxDecoration(
              border: Border.all(color: p.line),
              borderRadius: BorderRadius.circular(3),
              color: p.active.withValues(alpha: .4),
            )
          : null,
      child: Text(
        label,
        style: TextStyle(fontFamily: 'Chrome', fontSize: 10, color: p.muted),
      ),
    );
  }
}
