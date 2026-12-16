import 'dart:async';

import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../models/search_suggestion.dart';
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
    final keyboard = HardwareKeyboard.instance;
    final isModifier = keyboard.isMetaPressed || keyboard.isControlPressed;
    if (isModifier && event.logicalKey == LogicalKeyboardKey.keyT) {
      _openNewTab();
      return true;
    }
    // Cmd/Ctrl+W closes the active tab the way the sidebar's × does; on
    // the new-tab state there is no tab to close, so the key falls
    // through to the browser.
    if (isModifier && event.logicalKey == LogicalKeyboardKey.keyW) {
      final tab = ref.read(activeTabProvider);
      if (tab == null) return false;
      ref.read(studySessionProvider.notifier).closeTab(tab.uuid);
      return true;
    }
    // Ctrl+Tab walks the open tabs in opening order, wrapping at the end;
    // Ctrl+Shift+Tab walks them backwards. The control key is deliberate:
    // Cmd+Tab belongs to the OS.
    if (event.logicalKey == LogicalKeyboardKey.tab &&
        keyboard.isControlPressed &&
        !keyboard.isMetaPressed) {
      if (ref.read(studySessionProvider).space.tabs.isEmpty) return false;
      ref
          .read(studySessionProvider.notifier)
          .cycleTab(
            keyboard.isShiftPressed
                ? TabCycleDirection.previous
                : TabCycleDirection.next,
          );
      return true;
    }
    return false;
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
    ref.read(studySessionProvider.notifier).selectTab(null);
    _closePanel();
    setState(() => _newTabCounter++);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Narrow viewports and short landscape phones use the compact shell:
      // a three-column desktop row on a handset-length viewport leaves the
      // reading column too narrow for the chapter controls.
      final compact =
          constraints.maxWidth <= 700 || constraints.maxHeight < 480;
      // The panel belongs to a tab: the active tab's own request (or the
      // new-tab view's) decides both whether the panel is up and what it
      // shows, so switching tabs swaps panel states. The verse panel
      // mirrors the active tab's current anchor — the request carries no
      // anchor of its own.
      final panelRequest = ref.watch(activePanelProvider);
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
      if (!compact && _panelOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _closePanel();
        });
      }
      return ColoredBox(
        color: ShadTheme.of(context).colorScheme.background,
        child: SafeArea(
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
                          // Short landscape viewports get a drawer-width
                          // sheet instead of stretching the sidebar across a
                          // whole handset-width screen.
                          _openPanel(
                            constraints.maxHeight < 480
                                ? (constraints.maxWidth >
                                          ReadingLayout.rightPanelWidth
                                      ? ReadingLayout.rightPanelWidth
                                      : constraints.maxWidth)
                                : constraints.maxWidth,
                          );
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
                                if (panelRequest != null)
                                  Positioned.fill(
                                    child: RightPanel(
                                      request: panelRequest,
                                      verseAnchor: panelVerseAnchor,
                                      compact: true,
                                      onAfterNavigate: () => ref
                                          .read(tabPanelProvider.notifier)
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
                                    width: ReadingLayout.rightPanelWidth,
                                    child: RightPanel(
                                      request: panelRequest,
                                      verseAnchor: panelVerseAnchor,
                                      compact: false,
                                    ),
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
  /// Whether the search overlay is up over the reading page.
  bool _searchOpen = false;

  /// The last resolved page and the tab it belongs to, so a recomputation
  /// for the same tab never blanks the screen.
  String? _loadedTabUuid;
  TabPage? _loadedPage;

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

  /// Cmd/Ctrl+K opens this tab's search overlay — the hint under the
  /// reading page's search field. On the new-tab state there is no tab to
  /// search within and the field is already on screen, so the key falls
  /// through.
  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final keyboard = HardwareKeyboard.instance;
    final isModifier = keyboard.isMetaPressed || keyboard.isControlPressed;
    if (isModifier && event.logicalKey == LogicalKeyboardKey.keyK) {
      if (ref.read(activeTabProvider) == null) return false;
      if (!_searchOpen) setState(() => _searchOpen = true);
      return true;
    }
    return _handleArrowStep(event);
  }

  /// Left/right walk the active tab's chapters — the reading view's side
  /// arrows — and up/down walk its verses, within the chapter. The keys
  /// belong to the reading page, so a text field with focus (the search
  /// field), the search overlay, another route on top (the study-panel
  /// sheet) or any modifier keeps them elsewhere. Non-bible tabs have
  /// nothing to step and let the keys fall through.
  bool _handleArrowStep(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (_searchOpen ||
        keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        _textInputFocused) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    final anchor = ref.read(activeTabProvider)?.currentStudyTab;
    if (anchor == null ||
        anchor.kind != StudyTabKind.bible ||
        anchor.location == null) {
      return false;
    }
    final session = ref.read(studySessionProvider.notifier);
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        unawaited(session.stepChapter(-1));
      case LogicalKeyboardKey.arrowRight:
        unawaited(session.stepChapter(1));
      case LogicalKeyboardKey.arrowUp:
        unawaited(session.stepVerse(-1));
      case LogicalKeyboardKey.arrowDown:
        unawaited(session.stepVerse(1));
      default:
        return false;
    }
    return true;
  }

  /// Whether typing has focus anywhere: the search field's arrows move its
  /// suggestions, and a text field owns left/right for the caret.
  bool get _textInputFocused {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    return context.widget is EditableText ||
        context.findAncestorStateOfType<EditableTextState>() != null;
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(activeTabProvider);
    // unwrapPrevious: during a reload Riverpod hands back the old value —
    // only fresh data may claim the screen for its tab.
    final page = ref.watch(pageProvider).unwrapPrevious();

    ref.listen(activeTabProvider, (previous, next) {
      if (_searchOpen && next?.uuid != previous?.uuid) {
        setState(() => _searchOpen = false);
      }
    });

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
    if (!_searchOpen) return content;
    return Stack(
      children: [
        Positioned.fill(child: content),
        _SearchOverlay(
          compact: widget.compact,
          onSelect: _overrideWithSuggestion,
          onClose: () => setState(() => _searchOpen = false),
        ),
      ],
    );
  }

  /// The overlay's choice: the anchor takes over the active tab (pushed
  /// onto its history), the search is recorded, and a verse choice also
  /// opens the tab's verse panel — the same double duty the new-tab
  /// page's choice performs. The panel request carries no anchor: it
  /// mirrors the tab's current anchor, which is this choice.
  void _overrideWithSuggestion(SearchSuggestion suggestion) {
    final anchor = suggestion.anchor;
    if (anchor != null) {
      ref.read(studySessionProvider.notifier).overrideActiveTab(anchor);
      final verse = anchor.location?.verse;
      if (verse != null && verse > 1) {
        final tab = ref.read(activeTabProvider);
        if (tab != null) {
          ref
              .read(tabPanelProvider.notifier)
              .open(tab.uuid, const VersePanel());
        }
      }
    }
    setState(() => _searchOpen = false);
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
        onSearchTap: () => setState(() => _searchOpen = true),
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

/// The popup the reading page's search field opens: a scrim over the
/// reading page with a panel that mirrors the new-tab page — same search
/// field, same stored query and results — sized to keep the page it
/// covers visible around it. Choosing a row hands it to the host (the
/// anchor overrides the tab); the scrim, Escape and a resolved page all
/// close it.
class _SearchOverlay extends StatelessWidget {
  const _SearchOverlay({
    required this.compact,
    required this.onSelect,
    required this.onClose,
  });

  final bool compact;
  final void Function(SearchSuggestion suggestion) onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(
              color: ShadTheme.of(context).brightness == Brightness.dark
                  ? Colors.black.withValues(alpha: .45)
                  : Colors.black.withValues(alpha: .25),
            ),
          ),
        ),
        Align(
          alignment: compact ? Alignment.bottomCenter : Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 16 : 48,
              compact ? 16 : 56,
              compact ? 16 : 48,
              compact ? 16 : 56,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Material(
                color: p.canvas,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          MediaQuery.sizeOf(context).height *
                          (compact ? 0.8 : 0.7),
                    ),
                    child: NewTabView(
                      compact: true,
                      autofocus: true,
                      storeQuery: false,
                      onSelect: onSelect,
                      onEscape: onClose,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
