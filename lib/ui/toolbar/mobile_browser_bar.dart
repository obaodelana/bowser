import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/tab_title.dart';
import 'address_pill.dart';
import 'bar_control_container.dart';
import 'reading_search_field.dart';

/// The mobile bottom bar (issue #12, ≤700px reading pages): one row —
/// reference chip, filling search, tab-count button, overflow drop-up.
/// Secondary controls collapse into the drop-up (Back/Forward/Theme). The
/// reference chip opens the picker sheet (translation/book/chapter) as a
/// card floating above the bar; there is deliberately no Right-panel control
/// on mobile, and the rounded tab-count box opens the study-panel overlay.
///
/// The bar sits in the shell's column (not floating), so the reading
/// area above it keeps its height and the chevrons anchored to its
/// bottom stay just above this bar. It lifts with the keyboard via
/// [MediaQuery.viewInsets] padding in the shell.
class MobileBrowserBar extends ConsumerStatefulWidget {
  const MobileBrowserBar({super.key, required this.onToggleSidebar});
  final VoidCallback onToggleSidebar;

  @override
  ConsumerState<MobileBrowserBar> createState() => _MobileBrowserBarState();
}

class _MobileBrowserBarState extends ConsumerState<MobileBrowserBar> {
  final _menuPopover = ShadPopoverController();
  final _barLink = LayerLink();
  final _pickersOverlay = OverlayPortalController();
  bool _pickersOpen = false;

  @override
  void dispose() {
    _menuPopover.dispose();
    super.dispose();
  }

  void _openPickers() {
    if (_pickersOpen) return;
    setState(() => _pickersOpen = true);
    if (!_pickersOverlay.isShowing) _pickersOverlay.show();
  }

  void _closePickers() {
    if (_pickersOverlay.isShowing) _pickersOverlay.hide();
    if (_pickersOpen && mounted) setState(() => _pickersOpen = false);
  }

  void _togglePickers() {
    if (_pickersOpen) {
      _closePickers();
    } else {
      _openPickers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final anchor = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab,
      ),
    );
    final chipLabel = anchor == null
        ? 'New tab'
        : chapterTitleOf(anchor.title, anchor.resourceId);
    final tabCount = ref.watch(
      studySessionProvider.select((library) => library.space.tabs.length),
    );
    final session = ref.read(studySessionProvider.notifier);
    final canBack =
        anchor != null &&
        (ref.watch(
          studySessionProvider.select(
            (library) => library.space.activeTab?.canBack ?? false,
          ),
        ));
    final canForward =
        anchor != null &&
        (ref.watch(
          studySessionProvider.select(
            (library) => library.space.activeTab?.canForward ?? false,
          ),
        ));
    final panelOpen = ref.watch(
      activePanelProvider.select((request) => request != null),
    );
    final panelKey = ref.watch(
      activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
    );

    Widget menuRow(IconData icon, String label, VoidCallback? onTap) {
      return ShadButton.ghost(
        onPressed: onTap == null
            ? null
            : () {
                _menuPopover.hide();
                onTap();
              },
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

    // The reference picker card is hosted in an OverlayPortal anchored
    // above the bottom bar (not a Positioned overflowing a 72px Stack —
    // Flutter's RenderStack never hit-tests children outside its bounds,
    // which made the card's dropdowns and close button unclickable).
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 32).clamp(
          0.0,
          double.infinity,
        );
        return CompositedTransformTarget(
          link: _barLink,
          child: OverlayPortal(
            controller: _pickersOverlay,
            overlayChildBuilder: (overlayContext) {
              if (!_pickersOpen) return const SizedBox.shrink();
              return Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _closePickers,
                      child: const SizedBox.shrink(),
                    ),
                  ),
                  CompositedTransformFollower(
                    link: _barLink,
                    targetAnchor: Alignment.topLeft,
                    followerAnchor: Alignment.bottomLeft,
                    offset: const Offset(16, -8),
                    child: SizedBox(
                      width: cardWidth,
                      child: Material(
                        type: MaterialType.transparency,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.popover,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 24,
                                offset: const Offset(0, -6),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Reference',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: p.foreground,
                                    ),
                                  ),
                                  const Spacer(),
                                  QuietIconButton(
                                    label: 'Close reference pickers',
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: _closePickers,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // FittedBox: the pill's selects scale down
                              // cleanly rather than overflow narrow phones.
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: AddressPill(onNavigate: _closePickers),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: p.background,
                border: Border(top: BorderSide(color: p.border)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  if (anchor == null)
                    const TranslationControl()
                  else
                    BarControlContainer(
                      child: ShadButton.ghost(
                        onPressed: _togglePickers,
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
                                chipLabel,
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
                  const SizedBox(width: 8),
                  const Expanded(
                    child: ReadingSearchField(compact: true, opensAbove: true),
                  ),
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'Open study panel',
                    waitDuration: const Duration(milliseconds: 500),
                    child: BarControlContainer(
                      child: SizedBox(
                        width: 38,
                        child: ShadButton.ghost(
                          onPressed: widget.onToggleSidebar,
                          height: barControlHeight - 2,
                          padding: EdgeInsets.zero,
                          foregroundColor: p.foreground,
                          decoration: const ShadDecoration(
                            border: ShadBorder.none,
                            focusedBorder: ShadBorder.none,
                            secondaryBorder: ShadBorder.none,
                            secondaryFocusedBorder: ShadBorder.none,
                          ),
                          child: Center(
                            child: Text(
                              '$tabCount',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ShadPopover(
                    controller: _menuPopover,
                    padding: EdgeInsets.zero,
                    anchor: const ShadAnchorAuto(
                      targetAnchor: Alignment.topCenter,
                      followerAnchor: Alignment.bottomCenter,
                      offset: Offset(0, -8),
                    ),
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
                          menuRow(
                            Icons.arrow_back,
                            'Back',
                            canBack ? () => session.back() : null,
                          ),
                          menuRow(
                            Icons.arrow_forward,
                            'Forward',
                            canForward ? () => session.forward() : null,
                          ),
                          menuRow(
                            Icons.view_sidebar_outlined,
                            panelOpen ? 'Close panel' : 'Open panel',
                            () => ref
                                .read(tabPanelProvider.notifier)
                                .toggle(panelKey),
                          ),
                          menuRow(
                            Icons.light_mode_outlined,
                            'Theme',
                            () =>
                                ref.read(themeSettingProvider.notifier).cycle(),
                          ),
                        ],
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
          ),
        );
      },
    );
  }
}
