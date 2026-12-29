// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';
import '../config/layout.dart';
import '../widgets/icons/asset_icon.dart';
import '../widgets/quiet_icon_button.dart';
import 'address_pill.dart';
import 'reading_search_field.dart';
import 'reference_chip.dart';
import 'theme_toggle.dart';

export 'address_pill.dart';
export 'mobile_browser_bar.dart';
export 'reading_search_field.dart';
export 'reference_chip.dart';

/// The unified desktop browser bar (issue #12): one chrome surface holding
/// navigation, the translation selector (on wide screens), the single
/// [ReferenceChip] that toggles the full-screen reference selector, the
/// omnibox search, and panel/theme controls.
class BrowserBar extends ConsumerStatefulWidget {
  const BrowserBar({
    super.key,
    required this.compact,
    required this.onToggleSidebar,
    required this.sidebarVisible,
  });

  /// ≤700px layout (no history arrows).
  final bool compact;
  final VoidCallback onToggleSidebar;
  final bool sidebarVisible;

  @override
  ConsumerState<BrowserBar> createState() => _BrowserBarState();
}

class _BrowserBarState extends ConsumerState<BrowserBar> {
  final _overflowPopover = ShadPopoverController();

  @override
  void dispose() {
    _overflowPopover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 1100;
        final showTranslation =
            constraints.maxWidth > ReadingLayout.barTranslationMinWidth;
        final p = ShadTheme.of(context).colorScheme;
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
        final panelOpen = ref.watch(
          activePanelProvider.select((request) => request != null),
        );
        final panelKey = ref.watch(
          activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
        );

        final leading = <Widget>[
          QuietIconButton(
            label: widget.compact
                ? 'Open study panel'
                : widget.sidebarVisible
                ? 'Hide sidebar'
                : 'Show sidebar',
            onPressed: widget.onToggleSidebar,
            icon: AssetIcon(
              'assets/icons/sidebar.svg',
              color: p.mutedForeground,
              size: 18,
            ),
          ),
          if (!widget.compact) ...[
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
        ];

        final trailingWide = <Widget>[
          QuietIconButton(
            label: panelOpen ? 'Close panel' : 'Open panel',
            onPressed: () {
              ref.read(referenceSelectorOpenProvider.notifier).close();
              ref.read(tabPanelProvider.notifier).toggle(panelKey);
            },
            icon: Transform(
              transform: Matrix4.diagonal3Values(-1, 1, 1),
              alignment: Alignment.center,
              child: AssetIcon(
                'assets/icons/sidebar.svg',
                color: p.mutedForeground,
                size: 18,
              ),
            ),
          ),
          const ThemeToggleButton(),
        ];

        return SizedBox(
          height: ReadingLayout.toolbarHeight(widget.compact),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.compact ? 6 : 24),
            child: Row(
              children: [
                ...leading,
                const SizedBox(width: 8),
                if (showTranslation) ...[
                  const TranslationControl(),
                  const SizedBox(width: 8),
                ],
                const ReferenceChip(),
                const SizedBox(width: 10),
                Expanded(
                  child: ReadingSearchField(
                    key: const ValueKey('browser-search-field'),
                    compact: widget.compact,
                  ),
                ),
                if (wide || widget.compact)
                  ...trailingWide
                else
                  _OverflowButton(popover: _overflowPopover),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Narrow-bar overflow: right-panel toggle and theme in a drop-down card.
class _OverflowButton extends ConsumerWidget {
  const _OverflowButton({required this.popover});
  final ShadPopoverController popover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final panelOpen = ref.watch(
      activePanelProvider.select((request) => request != null),
    );
    final panelKey = ref.watch(
      activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
    );
    return ShadPopover(
      controller: popover,
      padding: EdgeInsets.zero,
      decoration: ShadDecoration(
        color: p.popover,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.border, width: 1),
          radius: BorderRadius.circular(10),
        ),
      ),
      popover: (context) => SizedBox(
        width: 220,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _menuRow(
              context,
              icon: Icons.view_sidebar_outlined,
              label: panelOpen ? 'Close panel' : 'Open panel',
              onTap: () {
                popover.hide();
                ref.read(referenceSelectorOpenProvider.notifier).close();
                ref.read(tabPanelProvider.notifier).toggle(panelKey);
              },
            ),
            _menuRow(
              context,
              icon: Icons.light_mode_outlined,
              label: 'Theme',
              onTap: () {
                popover.hide();
                ref.read(themeSettingProvider.notifier).cycle();
              },
            ),
          ],
        ),
      ),
      child: QuietIconButton(
        label: 'More controls',
        icon: const Icon(Icons.more_horiz, size: 18),
        onPressed: () => popover.toggle(),
      ),
    );
  }

  Widget _menuRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final p = ShadTheme.of(context).colorScheme;
    return ShadButton.ghost(
      onPressed: onTap,
      expands: true,
      height: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      foregroundColor: p.foreground,
      child: Row(
        children: [
          Icon(icon, size: 16, color: p.mutedForeground),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
