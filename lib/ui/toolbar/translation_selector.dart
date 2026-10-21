import 'package:flutter/material.dart';

import '../config/theme.dart';

class TranslationSelector extends StatelessWidget {
  const TranslationSelector({
    super.key,
    required this.short,
    required this.compact,
  });
  final bool short;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Bible translation',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'kjv',
          child: Text('King James Version', style: TextStyle(fontSize: 12)),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text(
            'American Standard Version — not loaded',
            style: TextStyle(fontSize: 11),
          ),
        ),
        PopupMenuItem(
          enabled: false,
          child: Text(
            'World English Bible — not loaded',
            style: TextStyle(fontSize: 11),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              short ? 'KJV' : 'King James Version',
              style: TextStyle(fontSize: compact ? 9 : 11, color: p.muted),
            ),
            Icon(Icons.keyboard_arrow_down, size: 13, color: p.muted),
          ],
        ),
      ),
    );
  }
}
