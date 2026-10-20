import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import 'new_tab_view.dart';
import 'layout.dart';
import 'reading_view.dart';
import 'shell_controller.dart';
import 'sidebar/mobile_study_panel.dart';
import 'sidebar/study_sidebar.dart';
import 'toolbar/reading_toolbar.dart';
import 'widgets/preview_search.dart';

/// Owns responsive layout and the transient drawer, not workspace data.
class ReadingShell extends StatefulWidget {
  const ReadingShell({super.key, required this.controller});
  final ShellController controller;

  @override
  State<ReadingShell> createState() => _ReadingShellState();
}

class _ReadingShellState extends State<ReadingShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _panelOpen = false;
  bool _desktopSidebarVisible = true;
  ShellController get controller => widget.controller;

  void _closePanel() => _scaffoldKey.currentState?.closeDrawer();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth <= 700;
      if (!compact && _panelOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _closePanel();
        });
      }
      return Scaffold(
        key: _scaffoldKey,
        drawerEnableOpenDragGesture: false,
        onDrawerChanged: (open) => _panelOpen = open,
        // Retain the drawer controller across breakpoints so an open panel can
        // finish closing when the window expands, rather than reopen on return.
        drawer: MobileStudyPanel(
          width: constraints.maxWidth,
          space: controller.space,
          spaces: fixtureSpaces,
          selectedId: controller.selectedId,
          selectedSpaceIndex: controller.spaceIndex,
          onSelect: (id) {
            _closePanel();
            controller.select(id);
          },
          onSelectSpace: (index) {
            _closePanel();
            controller.selectSpace(index);
          },
          onClose: _closePanel,
        ),
        body: SafeArea(
          child: Row(
            children: [
              if (!compact && _desktopSidebarVisible)
                SizedBox(
                  width: ReadingLayout.sidebarWidth,
                  child: StudySidebar(
                    compact: false,
                    space: controller.space,
                    spaces: fixtureSpaces,
                    selectedId: controller.selectedId,
                    selectedSpaceIndex: controller.spaceIndex,
                    onSelect: controller.select,
                    onSelectSpace: controller.selectSpace,
                  ),
                ),
              Expanded(
                child: Column(
                  children: [
                    ReadingToolbar(
                      compact: compact,
                      document: controller.document,
                      dark: controller.dark,
                      onBack: controller.canGoBack ? controller.back : null,
                      onForward: controller.canGoForward
                          ? controller.forward
                          : null,
                      onToggleTheme: controller.toggleTheme,
                      sidebarVisible: !compact && _desktopSidebarVisible,
                      onToggleSidebar: () {
                        if (compact) {
                          _scaffoldKey.currentState?.openDrawer();
                        } else {
                          setState(
                            () => _desktopSidebarVisible =
                                !_desktopSidebarVisible,
                          );
                        }
                      },
                    ),
                    Expanded(
                      child: controller.document == null
                          ? NewTabView(
                              onSelect: controller.select,
                              compact: compact,
                            )
                          : ReadingView(
                              key: ValueKey(controller.selectedId),
                              document: controller.document!,
                              compact: compact,
                            ),
                    ),
                    if (controller.document != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          ReadingLayout.pageGutter(compact),
                          20,
                          ReadingLayout.pageGutter(compact),
                          compact ? 24 : 32,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: ReadingLayout.readingMeasure,
                            ),
                            child: PreviewSearch(
                              compact: compact,
                              onPressed: () => controller.select(null),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
