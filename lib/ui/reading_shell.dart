import 'dart:async';

import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'new_tab_view.dart';
import 'config/layout.dart';
import 'config/shortcut_manager.dart';
import '../models/favourites.dart';
import 'panel/right_panel.dart';
import 'reading_view.dart';
import 'reference_selector/reference_selector.dart';
import '../models/tab.dart';
import '../models/tab_page.dart';
import '../state/shell_state.dart';
import 'sidebar/mobile_study_panel.dart';
import 'sidebar/study_sidebar.dart';
import 'toolbar/browser_bar.dart';
import 'widgets/tab_switcher_overlay.dart';

/// Owns responsive layout and the transient study-panel sheet, not workspace
/// data.
class ReadingShell extends ConsumerStatefulWidget {
  const ReadingShell({super.key});

  @override
  ConsumerState<ReadingShell> createState() => _ReadingShellState();
}

class _ReadingShellState extends ConsumerState<ReadingShell> {
  bool _panelOpen = false;
  bool _desktopSidebarVisible = true;
  bool _compact = false;
  double _studyPanelWidth = ReadingLayout.sidebarWidth;
  int _newTabCounter = 0;
  late final AppShortcutManager _shortcuts;

  @override
  void initState() {
    super.initState();
    _shortcuts = AppShortcutManager(
      readContext: _readShortcutContext,
      onAction: _handleShortcut,
      onTabCycleCommit: () =>
          ref.read(studySessionProvider.notifier).commitTabCycle(),
    )..attach();
    ref.listenManual<String?>(activeTabProvider.select((tab) => tab?.uuid), (
      prev,
      next,
    ) {
      if (prev != next && ref.read(referenceSelectorOpenProvider)) {
        ref.read(referenceSelectorOpenProvider.notifier).close();
      }
    });
    ref.listenManual<String>(activeSpaceIdProvider, (prev, next) {
      if (prev != next && ref.read(referenceSelectorOpenProvider)) {
        ref.read(referenceSelectorOpenProvider.notifier).close();
      }
    });
  }

  @override
  void dispose() {
    _shortcuts.detach();
    super.dispose();
  }

  ShortcutContext _readShortcutContext() {
    final route = ModalRoute.of(context);
    final tab = ref.read(activeTabProvider);
    final anchor = tab?.currentStudyTab;
    return ShortcutContext(
      isRouteCurrent: route == null || route.isCurrent,
      isMobilePanelOpen: _panelOpen,
      isTextInputFocused: AppShortcutManager.hasFocusedTextInput(),
      isNavMenuOpen: ref.read(navMenuOpenProvider),
      isReferenceSelectorOpen: ref.read(referenceSelectorOpenProvider),
      hasActiveTab: tab != null,
      isBibleTab:
          anchor != null &&
          anchor.kind == StudyTabKind.bible &&
          anchor.location != null,
      hasTabs: ref.read(studySessionProvider).space.tabs.isNotEmpty,
      isTabCycleOpen: ref.read(tabCycleProvider) != null,
    );
  }

  void _handleShortcut(AppShortcut shortcut) {
    final session = ref.read(studySessionProvider.notifier);
    switch (shortcut) {
      case AppShortcut.cancelTabCycle:
        session.cancelTabCycle();
      case AppShortcut.closeReferenceSelector:
        ref.read(referenceSelectorOpenProvider.notifier).close();
      case AppShortcut.newTab:
        _openNewTab();
      case AppShortcut.focusSearch:
        if (_panelOpen) _closePanel();
        ref.read(searchFocusRequestProvider.notifier).request();
      case AppShortcut.toggleSidebar:
        _toggleSidebar();
      case AppShortcut.toggleReferenceSelector:
        if (_panelOpen) _closePanel();
        ref.read(referenceSelectorOpenProvider.notifier).toggle();
      case AppShortcut.closeTab:
        final tab = ref.read(activeTabProvider);
        if (tab != null) session.closeTab(tab.uuid);
      case AppShortcut.nextTab:
        session.cycleTab(TabCycleDirection.next);
      case AppShortcut.previousTab:
        session.cycleTab(TabCycleDirection.previous);
      case AppShortcut.previousChapter:
        unawaited(session.stepChapter(-1));
      case AppShortcut.nextChapter:
        unawaited(session.stepChapter(1));
      case AppShortcut.previousVerse:
        unawaited(session.stepVerse(-1));
      case AppShortcut.nextVerse:
        unawaited(session.stepVerse(1));
    }
  }

  /// The panel is a sheet route over the shell's own navigator: closing it
  /// is a plain pop, and the route's future keeps [_panelOpen] honest for
  /// dismissals we did not ask for (barrier tap, back).
  void _closePanel() {
    if (!_panelOpen) return;
    _panelOpen = false;
    Navigator.of(context).pop();
  }

  void _openPanel(double width) {
    if (_panelOpen) return;
    _panelOpen = true;
    showMobileStudyPanel(context, width: width).whenComplete(() {
      if (mounted) setState(() => _panelOpen = false);
    });
  }

  void _openNewTab() {
    ref.read(referenceSelectorOpenProvider.notifier).close();
    ref.read(studySessionProvider.notifier).selectTab(null);
    _closePanel();
    setState(() => _newTabCounter++);
  }

  void _toggleSidebar() {
    if (_compact) {
      if (_panelOpen) {
        _closePanel();
      } else {
        _openPanel(_studyPanelWidth);
      }
    } else {
      setState(() => _desktopSidebarVisible = !_desktopSidebarVisible);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Narrow viewports and short landscape phones use the compact shell:
      // a three-column desktop row on a handset-length viewport leaves the
      // reading column too narrow for the chapter controls.
      final compact =
          constraints.maxWidth <= 700 || constraints.maxHeight < 480;
      _compact = compact;
      // The panel belongs to a tab: the active tab's own request (or the
      // new-tab view's) decides both whether the panel is up and what it
      // shows, so switching tabs swaps panel states. The verse panel
      // mirrors the active tab's current anchor — the request carries no
      // anchor of its own.
      final panelRequest = ref.watch(activePanelProvider);
      final refSelectorOpen = ref.watch(referenceSelectorOpenProvider);
      final panelKey = ref.watch(
        activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
      );
      final verseAnchor = ref.watch(
        studySessionProvider.select(
          (library) => library.space.activeTab?.currentStudyTab,
        ),
      );
      final panelVerseAnchor =
          panelRequest is VersePanel &&
              verseAnchor?.kind == StudyTabKind.bible &&
              verseAnchor?.location != null
          ? verseAnchor
          : null;
      // An open tab restored from older storage may still name a translation
      // that is no longer bundled. Resolve it to an available one instead of
      // letting the page fail to load behind a disabled selector.
      final installed = ref.watch(installedTranslationsProvider);
      if (verseAnchor != null &&
          verseAnchor.kind == StudyTabKind.bible &&
          installed.isNotEmpty &&
          !installed.contains(verseAnchor.resourceId)) {
        final preferred = ref.read(activeTranslationIdProvider);
        final target = installed.contains(preferred)
            ? preferred
            : installed.first;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref
              .read(studySessionProvider.notifier)
              .resolveUnavailableTranslation(target);
        });
      }
      if (!compact && _panelOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _closePanel();
        });
      }
      // Phones and short landscapes get a drawer-width overlay sheet rather
      // than stretching the sidebar across a whole handset-width screen.
      final studyPanelWidth = ReadingLayout.sidebarOverlayWidth(
        constraints.maxWidth,
      );
      _studyPanelWidth = studyPanelWidth;
      final mainWidth =
          constraints.maxWidth -
          (!compact && _desktopSidebarVisible ? ReadingLayout.sidebarWidth : 0);
      final showInlineTranslation =
          mainWidth <= ReadingLayout.barTranslationMinWidth;
      return ColoredBox(
        color: ShadTheme.of(context).colorScheme.background,
        child: SafeArea(
          child: Stack(
            children: [
              Row(
                children: [
                  if (!compact && _desktopSidebarVisible)
                    SizedBox(
                      width: ReadingLayout.sidebarWidth,
                      child: const StudySidebar(compact: false),
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        if (!compact)
                          BrowserBar(
                            compact: compact,
                            sidebarVisible: _desktopSidebarVisible,
                            onToggleSidebar: () {
                              setState(
                                () => _desktopSidebarVisible =
                                    !_desktopSidebarVisible,
                              );
                            },
                          ),
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: compact
                                    ? Stack(
                                        children: [
                                          Positioned.fill(
                                            child: _ReadingArea(
                                              key: ValueKey(_newTabCounter),
                                              compact: compact,
                                            ),
                                          ),
                                          if (panelRequest != null)
                                            Positioned.fill(
                                              child: RightPanel(
                                                request: panelRequest,
                                                verseAnchor: panelVerseAnchor,
                                                compact: true,
                                                onAfterNavigate: () => ref
                                                    .read(
                                                      tabPanelProvider.notifier,
                                                    )
                                                    .close(panelKey),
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
                                          if (panelRequest != null)
                                            SizedBox(
                                              width:
                                                  ReadingLayout.rightPanelWidth,
                                              child: RightPanel(
                                                request: panelRequest,
                                                verseAnchor: panelVerseAnchor,
                                                compact: false,
                                              ),
                                            ),
                                        ],
                                      ),
                              ),
                              if (refSelectorOpen)
                                Positioned.fill(
                                  child: ReferenceSelector(
                                    compact: compact,
                                    showInlineTranslation:
                                        showInlineTranslation,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (compact)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: MediaQuery.viewInsetsOf(context).bottom,
                            ),
                            child: MobileBrowserBar(
                              onToggleSidebar: () =>
                                  _openPanel(studyPanelWidth),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const Positioned.fill(child: TabSwitcherOverlay()),
            ],
          ),
        ),
      );
    },
  );
}

/// Watches the active tab and swaps the reading and new-tab views. The
/// reading page's search field opens the search overlay — a popup that
/// mirrors the new-tab page, where a chosen anchor takes over the tab
/// instead of opening a second one. Pages resolve asynchronously: a tab
/// switch shows a quiet loading state, an error shows a quiet failure
/// line, and a recomputed page for the same tab keeps the old content on
/// screen rather than flashing blank.
class _ReadingArea extends ConsumerStatefulWidget {
  const _ReadingArea({super.key, required this.compact});
  final bool compact;

  @override
  ConsumerState<_ReadingArea> createState() => _ReadingAreaState();
}

class _ReadingAreaState extends ConsumerState<_ReadingArea> {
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

    Widget content;
    if (page case AsyncData(:final value) when tab != null) {
      // A tab that resolves to nothing references no page — the new-tab
      // state, not a load in progress.
      if (value == null) {
        content = NewTabView(compact: widget.compact);
      } else {
        _loadedTabUuid = tab.uuid;
        _loadedPage = value;
        content = _pageView(value, tab);
      }
    } else if (tab != null &&
        _loadedTabUuid == tab.uuid &&
        _loadedPage != null) {
      // Content already on screen for this tab stays across a recompute; a
      // tab switch shows a quiet loading state until the new page lands.
      content = _pageView(_loadedPage!, tab);
    } else if (page.hasError && tab != null) {
      content = _PageStatus(
        compact: widget.compact,
        message: 'This page could not be loaded.',
      );
    } else {
      content = tab == null
          ? NewTabView(compact: widget.compact)
          : _PageStatus(compact: widget.compact, message: 'Loading…');
    }
    return content;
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
        onReferenceTap: (reference) => unawaited(
          ref.read(studySessionProvider.notifier).openReference(reference),
        ),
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
    final p = ShadTheme.of(context).colorScheme;
    return Center(
      child: Text(
        message,
        style: TextStyle(
          fontSize: compact ? 11 : 12,
          height: 1.6,
          color: p.mutedForeground,
        ),
      ),
    );
  }
}
