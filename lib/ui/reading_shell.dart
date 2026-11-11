import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'new_tab_view.dart';
import 'config/layout.dart';
import 'reading_view.dart';
import '../domain/models/tab.dart';
import '../state/shell_state.dart';
import 'sidebar/mobile_study_panel.dart';
import 'sidebar/study_sidebar.dart';
import 'toolbar/reading_toolbar.dart';

/// Owns responsive layout and the transient drawer, not workspace data.
class ReadingShell extends ConsumerStatefulWidget {
  const ReadingShell({super.key});

  @override
  ConsumerState<ReadingShell> createState() => _ReadingShellState();
}

class _ReadingShellState extends ConsumerState<ReadingShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _panelOpen = false;
  bool _desktopSidebarVisible = true;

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
          onClose: _closePanel,
        ),
        body: SafeArea(
          child: Row(
            children: [
              if (!compact && _desktopSidebarVisible)
                SizedBox(
                  width: ReadingLayout.sidebarWidth,
                  child: const StudySidebar(compact: false),
                ),
              Expanded(
                child: Column(
                  children: [
                    ReadingToolbar(
                      compact: compact,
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
                    Expanded(child: _ReadingArea(compact: compact)),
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

/// Watches the active tab and swaps the reading and new-tab views. The
/// reading page's search field asks for the new-tab view; opening any page
/// returns to reading.
class _ReadingArea extends ConsumerStatefulWidget {
  const _ReadingArea({required this.compact});
  final bool compact;

  @override
  ConsumerState<_ReadingArea> createState() => _ReadingAreaState();
}

class _ReadingAreaState extends ConsumerState<_ReadingArea> {
  bool _newTabRequested = false;

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(pageProvider);
    final tab = ref.watch(activeTabProvider);
    ref.listen(pageProvider, (_, next) {
      if (next != null && _newTabRequested) {
        setState(() => _newTabRequested = false);
      }
    });
    if (page == null || _newTabRequested) {
      return NewTabView(compact: widget.compact);
    }
    return ReadingView(
      key: ValueKey(tab?.uuid),
      page: page,
      isCommentary: tab?.currentStudyTab.kind == StudyTabKind.commentary,
      compact: widget.compact,
      onSearchTap: () => setState(() => _newTabRequested = true),
    );
  }
}
