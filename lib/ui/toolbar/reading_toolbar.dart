import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/icons/asset_icon.dart';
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
    // The history arrows retrace the active tab's own anchors; the tab
    // mutates in place, so the flags read from the live session.
    final canBack = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.canBack ?? false,
      ),
    );
    final canForward = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.canForward ?? false,
      ),
    );
    return SizedBox(
      height: ReadingLayout.toolbarHeight(compact),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 28),
        child: Row(
          children: [
            QuietIconButton(
              label: compact
                  ? 'Open study panel'
                  : sidebarVisible
                  ? 'Hide sidebar'
                  : 'Show sidebar',
              onPressed: onToggleSidebar,
              icon: AssetIcon(
                'assets/icons/sidebar.svg',
                color: ShadTheme.of(context).colorScheme.mutedForeground,
                size: 18,
              ),
            ),
            if (!compact) ...[
              // Per-tab history: each button retraces the active tab's own
              // anchors, greying at the ends of its history stack.
              QuietIconButton(
                label: 'Back',
                icon: const Icon(Icons.arrow_back, size: 16),
                onPressed: canBack
                    ? () => ref.read(studySessionProvider.notifier).back()
                    : null,
              ),
              QuietIconButton(
                label: 'Forward',
                icon: const Icon(Icons.arrow_forward, size: 16),
                onPressed: canForward
                    ? () => ref.read(studySessionProvider.notifier).forward()
                    : null,
              ),
            ],
            Expanded(
              child: ReferenceAddress(tab: tab, page: page, compact: compact),
            ),
            // The right panel's toggle: opens the active tab's panel (the
            // default listing when nothing was asked of it) or closes it.
            // The icon is the sidebar frame mirrored — the panel on the
            // other side.
            QuietIconButton(
              label: panelOpen ? 'Close panel' : 'Open panel',
              onPressed: () =>
                  ref.read(tabPanelProvider.notifier).toggle(panelKey),
              icon: Transform(
                transform: Matrix4.diagonal3Values(-1, 1, 1),
                alignment: Alignment.center,
                child: AssetIcon(
                  'assets/icons/sidebar.svg',
                  color: ShadTheme.of(context).colorScheme.mutedForeground,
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
