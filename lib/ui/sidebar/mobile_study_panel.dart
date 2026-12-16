import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../config/theme.dart';
import '../widgets/icons/asset_icon.dart';
import '../widgets/quiet_icon_button.dart';
import 'study_sidebar.dart';

/// Opens the study panel as a left sheet (full-width on narrow portrait
/// viewports, drawer-width on short landscape ones). The sheet is a modal
/// route, so it keeps focus, back and tap-outside dismissal like the drawer
/// it replaced; Escape is handled explicitly inside [MobileStudyPanel].
Future<void> showMobileStudyPanel(
  BuildContext context, {
  required double width,
}) => showShadSheet<void>(
  context: context,
  side: ShadSheetSide.left,
  barrierColor: Colors.black54,
  barrierLabel: 'Study panel',
  builder: (sheetContext) => MobileStudyPanel(
    width: width,
    onClose: () => Navigator.of(sheetContext).pop(),
  ),
);

/// The compact study panel: the sidebar behind a titled header, sized by the
/// width the sheet's host passes in.
class MobileStudyPanel extends StatelessWidget {
  const MobileStudyPanel({
    super.key,
    required this.width,
    required this.onClose,
  });
  final double width;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final short = MediaQuery.sizeOf(context).height < 480;
    return ShadSheet(
      constraints: BoxConstraints.tightFor(width: width),
      expandCrossSide: false,
      backgroundColor: p.sidebar,
      radius: BorderRadius.zero,
      border: const Border(),
      padding: EdgeInsets.zero,
      closeIcon: const SizedBox.shrink(),
      draggable: false,
      // The panel owns its scrolling (the sidebar list); an unbounded
      // dialog scroll view would strip the Expanded below its height.
      scrollable: false,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
        child: Focus(
          autofocus: true,
          child: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: short ? 40 : 56,
                  child: Row(
                    children: [
                      const Spacer(),
                      // The desktop side-panel button, mirrored like the
                      // toolbar's panel toggle: the panel on the other side.
                      QuietIconButton(
                        label: 'Close study panel',
                        onPressed: onClose,
                        icon: Transform(
                          transform: Matrix4.diagonal3Values(-1, 1, 1),
                          alignment: Alignment.center,
                          child: AssetIcon(
                            'assets/icons/sidebar.svg',
                            color: ShadTheme.of(context)
                                .colorScheme
                                .mutedForeground,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
                Expanded(
                  child: StudySidebar(
                    compact: false,
                    showShortcutHints: false,
                    onAfterNavigate: onClose,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
