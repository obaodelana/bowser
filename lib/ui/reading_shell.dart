import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'new_tab_view.dart';
import 'config/layout.dart';
import 'config/theme.dart';
import '../models/favourites.dart';
import 'panel/right_panel.dart';
import 'reading_view.dart';
import '../models/tab.dart';
import '../models/tab_page.dart';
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
  int _newTabCounter = 0;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final isModifier =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;
    if (isModifier &&
        (event.logicalKey == LogicalKeyboardKey.keyT ||
            event.logicalKey == LogicalKeyboardKey.keyK)) {
      _openNewTab();
      return true;
    }
    return false;
  }

  void _closePanel() => _scaffoldKey.currentState?.closeDrawer();

  void _openNewTab() {
    ref.read(studySessionProvider.notifier).selectTab(null);
    _closePanel();
    setState(() => _newTabCounter++);
  }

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
                    Expanded(
                      child: compact
                          ? Stack(
                              children: [
                                Positioned.fill(
                                  child: _ReadingArea(
                                    key: ValueKey(_newTabCounter),
                                    compact: compact,
                                  ),
                                ),
                                if (ref.watch(
                                  rightPanelProvider.select(
                                    (request) => request != null,
                                  ),
                                ))
                                  Positioned.fill(
                                    child: RightPanel(
                                      compact: true,
                                      onAfterNavigate: () => ref
                                          .read(rightPanelProvider.notifier)
                                          .close(),
                                    ),
                                  ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: _ReadingArea(
                                    key: ValueKey(_newTabCounter),
                                    compact: compact,
                                  ),
                                ),
                                if (ref.watch(
                                  rightPanelProvider.select(
                                    (request) => request != null,
                                  ),
                                ))
                                  SizedBox(
                                    width: ReadingLayout.rightPanelWidth,
                                    child: RightPanel(compact: false),
                                  ),
                              ],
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

/// Watches the active tab and swaps the reading and new-tab views. The
/// reading page's search field asks for the new-tab view; opening any page
/// returns to reading. Pages resolve asynchronously: a tab switch shows a
/// quiet loading state, an error shows a quiet failure line, and a
/// recomputed page for the same tab keeps the old content on screen rather
/// than flashing blank.
class _ReadingArea extends ConsumerStatefulWidget {
  const _ReadingArea({super.key, required this.compact});
  final bool compact;

  @override
  ConsumerState<_ReadingArea> createState() => _ReadingAreaState();
}

class _ReadingAreaState extends ConsumerState<_ReadingArea> {
  bool _newTabRequested = false;

  /// The last resolved page and the tab it belongs to, so a recomputation
  /// for the same tab never blanks the screen.
  String? _loadedTabUuid;
  TabPage? _loadedPage;

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(activeTabProvider);
    // unwrapPrevious: during a reload Riverpod hands back the old value —
    // only fresh data may claim the screen for its tab.
    final page = ref.watch(pageProvider).unwrapPrevious();

    ref.listen(pageProvider, (_, next) {
      if (next.value != null && _newTabRequested) {
        setState(() => _newTabRequested = false);
      }
    });
    ref.listen(activeTabProvider, (previous, next) {
      if (_newTabRequested && next?.uuid != previous?.uuid) {
        setState(() => _newTabRequested = false);
      }
    });

    if (_newTabRequested) {
      return NewTabView(compact: widget.compact);
    }
    if (page case AsyncData(:final value) when tab != null) {
      // A tab that resolves to nothing references no page — the new-tab
      // state, not a load in progress.
      if (value == null) return NewTabView(compact: widget.compact);
      _loadedTabUuid = tab.uuid;
      _loadedPage = value;
    }
    // Content already on screen for this tab stays across a recompute; a
    // tab switch shows a quiet loading state until the new page lands.
    if (tab != null && _loadedTabUuid == tab.uuid && _loadedPage != null) {
      return _pageView(_loadedPage!, tab);
    }
    if (page.hasError && tab != null) {
      return _PageStatus(
        compact: widget.compact,
        message: 'This page could not be loaded.',
      );
    }
    return tab == null
        ? NewTabView(compact: widget.compact)
        : _PageStatus(compact: widget.compact, message: 'Loading…');
  }

  Widget _pageView(TabPage page, Tab tab) {
    final cursor = ref.watch(chapterCursorProvider).value;
    final session = ref.read(studySessionProvider.notifier);
    final positions = ref.read(readingPositionsProvider);
    VoidCallback? step(int delta) =>
        cursor == null || (delta < 0 ? cursor.previous : cursor.next) == null
        ? null
        : () => session.stepChapter(delta);
    final anchor = tab.currentStudyTab;
    final isBibleChapter =
        anchor.kind == StudyTabKind.bible && anchor.location != null;
    final isFavourite =
        isBibleChapter &&
        ref.watch(
          favouritesProvider.select(
            (favourites) =>
                favourites.any((saved) => sameChapter(saved, anchor)),
          ),
        );
    // The saved offset only speaks for the anchor it was saved under: a
    // fresh navigation in this tab must still seat the new anchor, while
    // a plain tab switch away and back restores where the user left it.
    final saved = positions.forTab(tab.uuid);
    final restoreOffset = saved != null && saved.$1 == anchor ? saved.$2 : null;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            notification.metrics.hasContentDimensions) {
          positions.remember(tab.uuid, anchor, notification.metrics.pixels);
        }
        return false;
      },
      child: ReadingView(
        key: ValueKey(tab.uuid),
        page: page,
        isCommentary: anchor.kind == StudyTabKind.commentary,
        compact: widget.compact,
        location: anchor.location,
        restoreOffset: restoreOffset,
        onPreviousChapter: step(-1),
        onNextChapter: step(1),
        isFavourite: isFavourite,
        onToggleFavourite: isBibleChapter
            ? () => ref.read(favouritesProvider.notifier).toggle(anchor)
            : null,
        onSearchTap: () => setState(() => _newTabRequested = true),
      ),
    );
  }
}

/// The quiet placeholder while a page resolves or after a failure.
class _PageStatus extends StatelessWidget {
  const _PageStatus({required this.compact, required this.message});

  final bool compact;
  final String message;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return Center(
      child: Text(
        message,
        style: TextStyle(
          fontSize: compact ? 11 : 12,
          height: 1.6,
          color: p.muted,
        ),
      ),
    );
  }
}
