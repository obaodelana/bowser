import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/search_suggestion.dart';
import '../../state/shell_state.dart';
import '../config/shortcut_manager.dart';
import '../widgets/shortcut_hint.dart';
import '../widgets/suggestion_list.dart';
import 'bar_control_container.dart';

/// The omnibox: the only typed field in the bar. Reference completions
/// and keyword hits both land here (`searchSuggestionsProvider` already
/// merges them). Results render in an overlay anchored under the
/// field, exactly as wide as the field, with no scrim.
///
/// The field starts blank (the address dropdowns already name the
/// current reference). Cmd/Ctrl+L focuses it; the menu shows on focus
/// gain and hides on submit/Escape/outside tap — never bound to focus
/// loss alone, or a row under the pointer could unmount mid-press.
class ReadingSearchField extends ConsumerStatefulWidget {
  const ReadingSearchField({
    super.key,
    required this.compact,
    this.opensAbove = false,
  });
  final bool compact;

  /// Mobile bottom bar: results open upward instead of downward.
  final bool opensAbove;

  @override
  ConsumerState<ReadingSearchField> createState() => _ReadingSearchFieldState();
}

class _ReadingSearchFieldState extends ConsumerState<ReadingSearchField> {
  static const _debounceDuration = Duration(milliseconds: 125);

  final _controller = TextEditingController();
  final _focus = FocusNode();

  // The results menu is an OverlayPortal anchored to the field, NOT a
  // ShadPopover: ShadPopover requests focus for its internal node on
  // open, stealing it from this input (typing, Escape and the reading
  // page's arrow keys all broke — issue #12 review). The portal leaves
  // focus entirely with the field.
  final _layerLink = LayerLink();
  final _overlayController = OverlayPortalController();
  final _tapRegionGroupId = Object();
  bool _menuOpen = false;

  /// Assigned in initState: `ref` is unsafe to use inside dispose().
  late final NavMenuOpenState _navMenu;

  Timer? _debounceTimer;
  String _debouncedQuery = '';
  int _highlight = 0;
  bool _pointerMoved = false;
  double _fieldWidth = 320;
  bool _programmatic = false;
  bool _suppressAutoFocusMenu = false;

  bool get _isNewTab => ref.read(activeTabProvider) == null;

  @override
  void initState() {
    super.initState();
    _navMenu = ref.read(navMenuOpenProvider.notifier);
    _controller.addListener(_onText);
    _focus.addListener(_onFocus);
    // Cmd/Ctrl+L: whoever bumped the counter owns focus. Listen manually
    // so it works even while the field already has focus (re-select).
    ref.listenManual<int>(searchFocusRequestProvider, (prev, next) {
      if (prev != next) _focusAndOpen();
    });
    // Sync the field with the active destination: on the new-tab page it
    // restores the space's stored query (and auto-focuses on desktop); on
    // reading tabs it starts blank without touching the stored query.
    ref.listenManual<bool>(activeTabProvider.select((tab) => tab == null), (
      wasNewTab,
      isNewTab,
    ) {
      if (wasNewTab == isNewTab) return;
      if (isNewTab) {
        _syncNewTabState(autoFocus: !widget.compact);
      } else {
        _closePopover();
        _setText('');
        _focus.unfocus();
      }
    });
    ref.listenManual<String>(activeSpaceIdProvider, (prev, next) {
      if (prev != next && _isNewTab) {
        _syncNewTabState(autoFocus: !widget.compact);
      }
    });
    if (_isNewTab) {
      _syncNewTabState(autoFocus: !widget.compact);
    }
  }

  void _setText(String text) {
    _debounceTimer?.cancel();
    _programmatic = true;
    _controller.text = text;
    _controller.selection = TextSelection.collapsed(offset: text.length);
    _programmatic = false;
    _debouncedQuery = text;
    _highlight = 0;
    _pointerMoved = false;
    if (mounted) setState(() {});
  }

  void _syncNewTabState({required bool autoFocus}) {
    final spaceId = ref.read(activeSpaceIdProvider);
    final stored = ref.read(newTabQueryProvider)[spaceId] ?? '';
    _setText(stored);
    if (!autoFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isNewTab) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;
      // Auto-focus ready for typing; only pop open the results overlay
      // immediately when restoring a non-empty stored query so an empty
      // new-tab page isn't covered by a redundant recents menu.
      _suppressAutoFocusMenu = stored.isEmpty;
      _focus.requestFocus();
      if (stored.isNotEmpty) {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: stored.length,
        );
        _showMenu();
      }
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.removeListener(_onText);
    _focus.removeListener(_onFocus);
    if (_menuOpen) _navMenu.setOpen(false);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _isDebouncing =>
      _controller.text.isNotEmpty && _debouncedQuery != _controller.text;

  List<SearchSuggestion> get _selectable {
    if (_isDebouncing) return const <SearchSuggestion>[];
    return (ref.read(searchSuggestionsProvider(_debouncedQuery)).value ??
            const <SearchSuggestion>[])
        .where((row) => row.anchor != null)
        .toList();
  }

  void _onFocus() {
    if (!_focus.hasFocus) return;
    if (_suppressAutoFocusMenu) {
      _suppressAutoFocusMenu = false;
      if (mounted) setState(() {});
      return;
    }
    _focusAndOpen();
  }

  /// Focuses (if needed) and opens the results menu. The field is left
  /// blank on purpose (issue #12 review): the book/chapter dropdowns
  /// already name the current reference, and this omnibox is for
  /// searching for *new* things. Any existing text is selected so typing
  /// overwrites it. Focus is requested synchronously, so Cmd/Ctrl+L
  /// never feels swallowed.
  void _focusAndOpen() {
    ref.read(referenceSelectorOpenProvider.notifier).close();
    if (!_focus.hasFocus) _focus.requestFocus();
    if (_controller.text.isNotEmpty) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
    _debouncedQuery = _controller.text;
    _highlight = 0;
    _pointerMoved = false;
    if (mounted) setState(() {});
    _showMenu();
  }

  /// Shows the results overlay and marks nav menus open (the reading
  /// page's arrow handler stands down while this is true). Every close
  /// path goes through [_closePopover], so the flag cannot stick —
  /// sticking was what killed the arrow keys (issue #12 review).
  void _showMenu() {
    if (!mounted) return;
    if (!_menuOpen) setState(() => _menuOpen = true);
    if (!_overlayController.isShowing) _overlayController.show();
    ref.read(navMenuOpenProvider.notifier).setOpen(true);
  }

  void _closePopover() {
    if (_overlayController.isShowing) _overlayController.hide();
    if (mounted && _menuOpen) setState(() => _menuOpen = false);
    if (mounted) ref.read(navMenuOpenProvider.notifier).setOpen(false);
  }

  void _onText() {
    if (_programmatic) return;
    _highlight = 0;
    _pointerMoved = false;
    final text = _controller.text;
    if (_isNewTab) {
      final spaceId = ref.read(activeSpaceIdProvider);
      ref.read(newTabQueryProvider.notifier).set(spaceId, text);
    }
    if (text.isNotEmpty && !_menuOpen) {
      _showMenu();
    }
    if (text.isEmpty) {
      _debounceTimer?.cancel();
      _debouncedQuery = '';
      setState(() {});
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (!mounted) return;
      setState(() {
        _debouncedQuery = text;
        _highlight = 0;
        _pointerMoved = false;
      });
    });
    setState(() {});
  }

  Future<void> _onSubmitted(String value) async {
    _debounceTimer?.cancel();
    if (_debouncedQuery != value) {
      _debouncedQuery = value;
      setState(() {});
    }
    final sub = ref.listenManual<AsyncValue<List<SearchSuggestion>>>(
      searchSuggestionsProvider(value),
      (prev, next) {},
    );
    try {
      final rows = await ref.read(searchSuggestionsProvider(value).future);
      final selectable = rows.where((row) => row.anchor != null).toList();
      if (selectable.isNotEmpty) {
        _choose(selectable[min(_highlight, selectable.length - 1)]);
      }
    } catch (_) {
      // Nothing valid resolved; keep the popover up for correction.
    } finally {
      sub.close();
    }
  }

  /// The bar's choice semantics: take over the active tab (history push),
  /// or open a new tab when there is none. Verse choices also open the
  /// verse panel, mirroring the old overlay/inline behaviour.
  void _choose(SearchSuggestion suggestion) {
    final anchor = suggestion.anchor;
    final wasNewTab = _isNewTab;
    final spaceId = ref.read(activeSpaceIdProvider);
    _closePopover();
    if (anchor == null) return;
    if (wasNewTab && !suggestion.fromKeywordSearch) {
      // A reference clears the stored new-tab query once opened; keyword
      // searches keep theirs so returning to the new-tab page restores them.
      ref.read(newTabQueryProvider.notifier).set(spaceId, '');
    }
    ref.read(studySessionProvider.notifier).overrideActiveTab(anchor);
    _setText('');
    _focus.unfocus();
    final verse = anchor.location?.verse;
    if (verse != null && verse > 1) {
      final tab = ref.read(activeTabProvider);
      if (tab != null) {
        ref.read(tabPanelProvider.notifier).open(tab.uuid, const VersePanel());
      }
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _closePopover();
      _focus.unfocus();
      return KeyEventResult.handled;
    }
    final count = _selectable.length;
    if (count == 0) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _highlight = (_highlight + 1) % count);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _highlight = (_highlight - 1 + count) % count);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final compact = widget.compact;
    final suggestions = _isDebouncing
        ? const <SearchSuggestion>[]
        : (ref
                  .watch(searchSuggestionsProvider(_debouncedQuery))
                  .unwrapPrevious()
                  .value ??
              const <SearchSuggestion>[]);
    final selectable = suggestions.where((row) => row.anchor != null).length;
    if (_highlight >= selectable) _highlight = 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        _fieldWidth = constraints.maxWidth;
        final focused = _focus.hasFocus;
        const transparentInput = ShadDecoration(
          border: ShadBorder.none,
          focusedBorder: ShadBorder.none,
          secondaryBorder: ShadBorder.none,
          secondaryFocusedBorder: ShadBorder.none,
          disableSecondaryBorder: true,
        );
        return TapRegion(
          groupId: _tapRegionGroupId,
          onTapOutside: (_) {
            if (_menuOpen) _closePopover();
            if (_focus.hasFocus) _focus.unfocus();
          },
          child: Focus(
            canRequestFocus: false,
            onKeyEvent: _handleKey,
            child: Listener(
              onPointerMove: (_) => _pointerMoved = true,
              child: CompositedTransformTarget(
                link: _layerLink,
                child: OverlayPortal(
                  controller: _overlayController,
                  overlayChildBuilder: (overlayContext) {
                    if (!_menuOpen) return const SizedBox.shrink();
                    // Stack provides loose constraints so SizedBox(width:
                    // _fieldWidth) matches the field width instead of
                    // inheriting OverlayPortal's tight screen constraints.
                    return Stack(
                      children: [
                        CompositedTransformFollower(
                          link: _layerLink,
                          targetAnchor: widget.opensAbove
                              ? Alignment.topLeft
                              : Alignment.bottomLeft,
                          followerAnchor: widget.opensAbove
                              ? Alignment.bottomLeft
                              : Alignment.topLeft,
                          offset: widget.opensAbove
                              ? const Offset(0, -4)
                              : const Offset(0, 4),
                          // Exactly as wide as the field (issue #12 review):
                          // fixed-width box, padding inside it. Wrapped in a
                          // shared TapRegion so clicking a result row stays
                          // inside while clicking sidebar/page controls closes
                          // the menu without eating the tap.
                          child: TapRegion(
                            groupId: _tapRegionGroupId,
                            child: SizedBox(
                              width: _fieldWidth,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: p.popover,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: p.border),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.12,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 420,
                                    ),
                                    child: SingleChildScrollView(
                                      primary: false,
                                      child: SuggestionList(
                                        suggestions: suggestions,
                                        highlight: _highlight,
                                        compact: true,
                                        onSelect: _choose,
                                        onHover: (index) {
                                          if (!_pointerMoved) return;
                                          setState(() => _highlight = index);
                                        },
                                        emptyHint: _debouncedQuery.isEmpty
                                            ? 'Try John 1:1   or   “in the beginning”'
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  child: BarControlContainer(
                    focused: focused,
                    expand: true,
                    child: ShadInput(
                      key: const ValueKey('browser-search-field-input'),
                      controller: _controller,
                      focusNode: _focus,
                      onSubmitted: _onSubmitted,
                      style: TextStyle(
                        fontSize: compact ? 10 : 12,
                        height: 1.5,
                        color: p.foreground,
                      ),
                      cursorColor: p.mutedForeground,
                      placeholder: Text(
                        'Go to a passage or search your books',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: compact ? 10 : 12,
                          height: 1.5,
                          color: p.mutedForeground,
                        ),
                      ),
                      leading: Icon(
                        Icons.search,
                        size: compact ? 15 : 18,
                        color: focused ? p.foreground : p.mutedForeground,
                      ),
                      trailing: ref.watch(hardwareKeyboardConnectedProvider)
                          ? ShortcutHint(
                              AppShortcut.focusSearch.hintLabel(context),
                              bordered: true,
                            )
                          : null,
                      gap: compact ? 10 : 14,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 12 : 16,
                        vertical: 6,
                      ),
                      decoration: transparentInput,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
