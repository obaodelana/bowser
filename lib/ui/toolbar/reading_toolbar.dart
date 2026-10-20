import 'package:flutter/material.dart';

import '../../data/fixtures.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/icons/asset_icon.dart';
import '../theme.dart';
import '../layout.dart';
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
    required this.onToggleSidebar,
    required this.sidebarVisible,
  });
  final bool compact;
  final ReadingDocument? document;
  final bool dark;
  final VoidCallback onToggleTheme;
  final VoidCallback? onBack;
  final VoidCallback? onForward;
  final VoidCallback onToggleSidebar;
  final bool sidebarVisible;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: ReadingLayout.toolbarHeight(compact),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 28),
      child: Row(
        children: [
          IconButton(
            tooltip: compact
                ? 'Open study panel'
                : sidebarVisible
                ? 'Hide sidebar'
                : 'Show sidebar',
            onPressed: onToggleSidebar,
            icon: AssetIcon(
              'assets/icons/sidebar.svg',
              color: ReadingPalette.of(context).muted,
              size: 18,
            ),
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
