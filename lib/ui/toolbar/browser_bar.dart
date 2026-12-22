import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';
import '../config/layout.dart';
import '../widgets/icons/asset_icon.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/tab_title.dart';
import 'address_pill.dart';
import 'bar_control_container.dart';
import 'reading_search_field.dart';
import 'theme_toggle.dart';

export 'address_pill.dart';
export 'mobile_browser_bar.dart';
export 'reading_search_field.dart';

/// The unified browser bar (issue #12): one chrome surface replacing the
/// old header toolbar + reading-page footer search.
///
/// Wide (>1100px main width): sidebar toggle, history arrows, segmented
/// reference address (translation / book / chapter dropdowns), the omnibox
/// search filling the remaining width, right-panel toggle, theme.
///
/// Narrow (701–1100): a compact reference chip (opens the pickers) and an
/// overflow drop-up holding the panel/theme controls.
///
/// Mobile (≤700) reuses this bar at the top for now; Phase 6 moves it to a
/// bottom row. The new-tab page drops the bar entirely in Phase 7.
///
/// The address is dropdowns, never typed into; the search field is the
/// only editable field in the bar. Cmd/Ctrl+L focuses it (see
/// [searchFocusRequestProvider]).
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
  final _chipPopover = ShadPopoverController();
  final _overflowPopover = ShadPopoverController();

  @override
  void dispose() {
    _chipPopover.dispose();
    _overflowPopover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 1100;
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
        final hasActiveTab = ref.watch(
          activeTabProvider.select((tab) => tab != null),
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
            onPressed: () =>
                ref.read(tabPanelProvider.notifier).toggle(panelKey),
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
                // Wide desktop: translation gets its own inline control
                // beside the book/chapter pill. On smaller screens it
                // folds into the reference chip's popover (issue #12 review).
                // On the new-tab page there is no active passage, so only
                // the translation picker is shown (issue #34).
                if (!hasActiveTab)
                  const TranslationControl()
                else if (wide) ...[
                  const TranslationControl(),
                  const SizedBox(width: 8),
                  const AddressPill(includeTranslation: false),
                ] else
                  _ReferenceChip(popover: _chipPopover),
                const SizedBox(width: 10),
                Expanded(
                  child: ReadingSearchField(
                    key: const ValueKey('browser-search-field'),
                    compact: widget.compact,
                  ),
                ),
                if (wide || widget.compact)
                  ...trailingWide
                else ...[
                  _OverflowButton(popover: _overflowPopover),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Narrow-bar reference chip: names the current chapter and opens the
/// full [AddressPill] pickers in a popover below the bar.
class _ReferenceChip extends ConsumerWidget {
  const _ReferenceChip({required this.popover});
  final ShadPopoverController popover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final anchor = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab,
      ),
    );
    final label = anchor == null
        ? 'New tab'
        : chapterTitleOf(anchor.title, anchor.resourceId);
    return ShadPopover(
      controller: popover,
      // Share this groupId with AddressPill's nested ShadSelects so tapping
      // a book/chapter/translation option inside the overlay does not trip
      // onTapOutside and dismiss the outer reference popover.
      groupId: popover,
      padding: EdgeInsets.zero,
      decoration: ShadDecoration(
        color: p.popover,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.border, width: 1),
          radius: BorderRadius.circular(10),
        ),
      ),
      popover: (context) => Padding(
        padding: const EdgeInsets.all(8),
        child: AddressPill(
          includeTranslation: true,
          popoverGroupId: popover,
          onNavigate: popover.hide,
        ),
      ),
      child: BarControlContainer(
        child: ShadButton.ghost(
          onPressed: () => popover.toggle(),
          height: barControlHeight - 2,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          foregroundColor: p.foreground,
          decoration: const ShadDecoration(
            border: ShadBorder.none,
            focusedBorder: ShadBorder.none,
            secondaryBorder: ShadBorder.none,
            secondaryFocusedBorder: ShadBorder.none,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down,
                size: 13,
                color: p.mutedForeground,
              ),
            ],
          ),
        ),
      ),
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
