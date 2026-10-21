import 'package:flutter/material.dart';

import '../config/theme.dart';

class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    super.key,
    required this.dark,
    required this.onToggleTheme,
  });
  final bool dark;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Settings',
    icon: Icon(
      Icons.settings_outlined,
      size: 17,
      color: ReadingPalette.of(context).muted,
    ),
    iconSize: 17,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 220),
    onSelected: (_) => onToggleTheme(),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: 'theme',
        child: Row(
          children: [
            Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 16,
            ),
            const SizedBox(width: 12),
            Text(
              dark ? 'Switch to light theme' : 'Switch to dark theme',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      const PopupMenuItem(
        enabled: false,
        child: Text(
          'Visual preview · KJV excerpts',
          style: TextStyle(fontSize: 10),
        ),
      ),
    ],
  );
}
