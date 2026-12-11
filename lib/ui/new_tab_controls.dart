import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../state/shell_state.dart';
import 'widgets/quiet_icon_button.dart';

/// The new-tab page's floating controls (issue #12, Phase 7): the page
/// carries no top/bottom bar at all. Top-right sit the Favourites panel
/// button and a three-dot menu (theme); a larger Tabs FAB floats at the
/// bottom-right, opening the study panel on mobile and toggling the
/// sidebar on desktop.
///
/// Overlay placement (not bar layout) is deliberate: the controls ride
/// above the page content in the shell's reading stack, so the inline
/// search keeps its centred composition.
class NewTabControls extends ConsumerStatefulWidget {
  const NewTabControls({
    super.key,
    required this.compact,
    required this.sidebarVisible,
    required this.onToggleTabs,
  });

  /// ≤700px: the FAB opens the study-panel sheet.
  final bool compact;

  /// Desktop only: whether the sidebar is currently shown (FAB tooltip).
  final bool sidebarVisible;
  final VoidCallback onToggleTabs;

  @override
  ConsumerState<NewTabControls> createState() => _NewTabControlsState();
}

class _NewTabControlsState extends ConsumerState<NewTabControls> {
  final _menuPopover = ShadPopoverController();

  @override
  void dispose() {
    _menuPopover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final panelOpen = ref.watch(
      activePanelProvider.select((request) => request != null),
    );
    final fabLabel = widget.compact
        ? 'Open study panel'
        : widget.sidebarVisible
        ? 'Hide sidebar'
        : 'Show sidebar';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              QuietIconButton(
                label: panelOpen ? 'Close panel' : 'Open panel',
                icon: Transform(
                  transform: Matrix4.diagonal3Values(-1, 1, 1),
                  alignment: Alignment.center,
                  child: const Icon(Icons.view_sidebar_outlined, size: 18),
                ),
                onPressed: () =>
                    ref.read(tabPanelProvider.notifier).toggle(newTabPanelKey),
              ),
              ShadPopover(
                controller: _menuPopover,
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
                  child: ShadButton.ghost(
                    onPressed: () {
                      _menuPopover.hide();
                      ref.read(themeSettingProvider.notifier).cycle();
                    },
                    expands: true,
                    height: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    foregroundColor: p.foreground,
                    child: Row(
                      children: [
                        Icon(
                          Icons.light_mode_outlined,
                          size: 16,
                          color: p.mutedForeground,
                        ),
                        const SizedBox(width: 10),
                        const Text('Theme', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                child: QuietIconButton(
                  label: 'More controls',
                  icon: const Icon(Icons.more_horiz, size: 18),
                  onPressed: () => _menuPopover.toggle(),
                ),
              ),
            ],
          ),
        ),
        // The FAB is mobile-only (issue #12 review): desktop has the
        // sidebar toggle in the browser bar on reading pages, and the
        // sidebar simply stays visible on the desktop new-tab page.
        if (widget.compact)
          Positioned(
            right: 16,
            bottom: 16,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.popover,
                border: Border.all(color: p.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: QuietIconButton(
                label: fabLabel,
                icon: const Icon(Icons.view_sidebar_outlined, size: 24),
                size: 56,
                onPressed: widget.onToggleTabs,
              ),
            ),
          ),
      ],
    );
  }
}
