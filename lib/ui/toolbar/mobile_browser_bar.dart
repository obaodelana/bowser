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
/// reference chip, filling search, overflow drop-up. Secondary controls
/// collapse into the drop-up with **Tabs last** (closest to the thumb
/// when the menu opens upward). The reference chip opens the picker
/// sheet (translation/book/chapter) as a card floating above the bar;
/// there is deliberately no Right-panel control on mobile.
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
  bool _pickersOpen = false;

  @override
  void dispose() {
    _menuPopover.dispose();
    super.dispose();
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

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (_pickersOpen)
          Positioned(
            left: 16,
            right: 16,
            bottom: 80,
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
                        onPressed: () => setState(() => _pickersOpen = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // FittedBox: the pill's selects size to their widest
                  // option; scale down rather than overflow the sheet.
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AddressPill(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Container(
          height: 72,
          decoration: BoxDecoration(
            color: p.background,
            border: Border(top: BorderSide(color: p.border)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              BarControlContainer(
                child: ShadButton.ghost(
                  onPressed: () => setState(() => _pickersOpen = !_pickersOpen),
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
              const SizedBox(width: 8),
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
                        Icons.light_mode_outlined,
                        'Theme',
                        () => ref.read(themeSettingProvider.notifier).cycle(),
                      ),
                      // Tabs last: closest to the thumb in the upward menu.
                      menuRow(
                        Icons.view_sidebar_outlined,
                        'Tabs',
                        widget.onToggleSidebar,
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
      ],
    );
  }
}
