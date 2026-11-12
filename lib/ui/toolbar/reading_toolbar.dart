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
    // The panel belongs to a tab: the toggle drives the active tab's own
    // entry (or the new-tab view's), so it swaps with the tabs.
    final panelOpen = ref.watch(
      activePanelProvider.select((request) => request != null),
    );
    final panelKey = ref.watch(
      activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
    );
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
            // The right panel's toggle: opens the active tab's panel (the
            // default listing when nothing was asked of it) or closes it.
            // The icon is the sidebar frame mirrored — the panel on the
            // other side.
            IconButton(
              tooltip: panelOpen ? 'Close panel' : 'Open panel',
              onPressed: () =>
                  ref.read(tabPanelProvider.notifier).toggle(panelKey),
              icon: Transform(
                transform: Matrix4.diagonal3Values(-1, 1, 1),
                alignment: Alignment.center,
                child: AssetIcon(
                  'assets/icons/sidebar.svg',
                  color: ReadingPalette.of(context).muted,
                  size: 18,
                ),
              ),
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
