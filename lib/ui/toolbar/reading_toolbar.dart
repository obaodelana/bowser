import 'package:flutter/material.dart';

import '../../data/fixtures.dart';
import '../widgets/quiet_icon_button.dart';
import 'reference_address.dart';
import 'settings_menu.dart';

class ReadingToolbar extends StatelessWidget {
  const ReadingToolbar({
    super.key,
    required this.compact,
    required this.document,
    required this.dark,
    required this.onToggleTheme,
    this.onBack,
    this.onForward,
    this.onOpenPanel,
  });
  final bool compact;
  final ReadingDocument? document;
  final bool dark;
  final VoidCallback onToggleTheme;
  final VoidCallback? onBack;
  final VoidCallback? onForward;
  final VoidCallback? onOpenPanel;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 57,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 22),
      child: Row(
        children: [
          if (compact)
            IconButton(
              tooltip: 'Open study panel',
              onPressed: onOpenPanel,
              icon: const Icon(Icons.view_sidebar_outlined, size: 20),
            ),
          if (!compact) ...[
            QuietIconButton(
              label: 'Back',
              icon: Icons.arrow_back,
              onPressed: onBack,
            ),
            QuietIconButton(
              label: 'Forward',
              icon: Icons.arrow_forward,
              onPressed: onForward,
            ),
          ],
          Expanded(
            child: ReferenceAddress(document: document, compact: compact),
          ),
          if (!compact)
            const QuietIconButton(
              label: 'Split view — not available in this preview',
              icon: Icons.vertical_split_outlined,
            ),
          SettingsMenu(dark: dark, onToggleTheme: onToggleTheme),
        ],
      ),
    ),
  );
}
