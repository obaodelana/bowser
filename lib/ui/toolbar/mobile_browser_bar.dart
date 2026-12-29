// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';
import '../config/layout.dart';
import '../widgets/quiet_icon_button.dart';
import 'address_pill.dart';
import 'bar_control_container.dart';
import 'reading_search_field.dart';
import 'reference_chip.dart';

/// The mobile bottom bar (issue #12, ≤700px): one row — unified
/// [ReferenceChip] toggling the full-screen reference selector above the bar,
/// filling search field, tab-count button, and overflow drop-up.
class MobileBrowserBar extends ConsumerStatefulWidget {
  const MobileBrowserBar({super.key, required this.onToggleSidebar});
  final VoidCallback onToggleSidebar;

  @override
  ConsumerState<MobileBrowserBar> createState() => _MobileBrowserBarState();
}

class _MobileBrowserBarState extends ConsumerState<MobileBrowserBar> {
  final _menuPopover = ShadPopoverController();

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final showTranslation =
            constraints.maxWidth > ReadingLayout.barTranslationMinWidth;
        return Container(
          height: 72,
          decoration: BoxDecoration(
            color: p.background,
            border: Border(top: BorderSide(color: p.border)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              if (showTranslation) ...[
                const TranslationControl(),
                const SizedBox(width: 8),
              ],
              const ReferenceChip(maxWidth: 132),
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
                      onPressed: () {
                        ref
                            .read(referenceSelectorOpenProvider.notifier)
                            .close();
                        widget.onToggleSidebar();
                      },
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
                        canBack
                            ? () {
                                ref
                                    .read(
                                      referenceSelectorOpenProvider.notifier,
                                    )
                                    .close();
                                session.back();
                              }
                            : null,
                      ),
                      menuRow(
                        Icons.arrow_forward,
                        'Forward',
                        canForward
                            ? () {
                                ref
                                    .read(
                                      referenceSelectorOpenProvider.notifier,
                                    )
                                    .close();
                                session.forward();
                              }
                            : null,
                      ),
                      menuRow(
                        Icons.view_sidebar_outlined,
                        panelOpen ? 'Close panel' : 'Open panel',
                        () {
                          ref
                              .read(referenceSelectorOpenProvider.notifier)
                              .close();
                          ref.read(tabPanelProvider.notifier).toggle(panelKey);
                        },
                      ),
                      menuRow(
                        Icons.light_mode_outlined,
                        'Theme',
                        () => ref.read(themeSettingProvider.notifier).cycle(),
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
        );
      },
    );
  }
}
