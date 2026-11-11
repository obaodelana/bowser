import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/shell_state.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/icons/asset_icon.dart';
import '../config/theme.dart';
import '../config/layout.dart';
import 'reference_address.dart';
import 'settings_menu.dart';

class ReadingToolbar extends ConsumerWidget {
  const ReadingToolbar({
    super.key,
    required this.compact,
    required this.onToggleSidebar,
    required this.sidebarVisible,
  });
  final bool compact;
  final VoidCallback onToggleSidebar;
  final bool sidebarVisible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(pageProvider).value;
    final tab = ref.watch(activeTabProvider);
    final dark = ref.watch(darkModeProvider);
    return SizedBox(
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
              // Reserved for per-tab location history. The tab model already
              // has immutable locations; stacks of them power these later.
              const QuietIconButton(label: 'Back', icon: Icons.arrow_back),
              const QuietIconButton(
                label: 'Forward',
                icon: Icons.arrow_forward,
              ),
            ],
            Expanded(
              child: ReferenceAddress(tab: tab, page: page, compact: compact),
            ),
            if (!compact)
              const QuietIconButton(
                label: 'Split view — not available in this preview',
                icon: Icons.vertical_split_outlined,
              ),
            SettingsMenu(
              dark: dark,
              onToggleTheme: () => ref.read(darkModeProvider.notifier).toggle(),
            ),
          ],
        ),
      ),
    );
  }
}
