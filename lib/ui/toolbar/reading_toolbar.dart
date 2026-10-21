import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell_state.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/icons/asset_icon.dart';
import '../theme.dart';
import '../layout.dart';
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
    final document = ref.watch(documentProvider);
    final dark = ref.watch(darkModeProvider);
    final history = ref.watch(
      readingHistoryProvider.select(
        (history) => (history.canGoBack, history.canGoForward),
      ),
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
              QuietIconButton(
                label: 'Back',
                icon: Icons.arrow_back,
                onPressed: history.$1
                    ? () => ref.read(readingHistoryProvider.notifier).back()
                    : null,
              ),
              QuietIconButton(
                label: 'Forward',
                icon: Icons.arrow_forward,
                onPressed: history.$2
                    ? () => ref.read(readingHistoryProvider.notifier).forward()
                    : null,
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
