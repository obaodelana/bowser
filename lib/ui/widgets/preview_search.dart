import 'package:flutter/material.dart';

import '../shortcut_hint.dart';
import '../theme.dart';

class PreviewSearch extends StatelessWidget {
  const PreviewSearch({
    super.key,
    required this.compact,
    this.onPressed,
    this.newTab = false,
  });
  final bool compact;
  final VoidCallback? onPressed;
  final bool newTab;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 20,
          vertical: compact ? 16 : 20,
        ),
        foregroundColor: p.muted,
        side: BorderSide(color: p.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: compact ? 15 : 18),
          SizedBox(width: compact ? 8 : 13),
          Expanded(
            child: Text(
              'Go to a passage or search your books',
              style: TextStyle(fontSize: compact ? 10 : 12, height: 1.5),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            ShortcutHint(
              newTab ? '↵' : '${shortcutModifier(context)} K',
              bordered: true,
            ),
          ],
        ],
      ),
    );
  }
}
