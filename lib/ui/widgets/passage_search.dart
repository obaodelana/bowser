import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/search_suggestion.dart';
import '../../state/shell_state.dart';
import 'favourites_section.dart';
import 'shortcut_hint.dart';
import 'suggestion_list.dart';

/// The passage search field with its results inline below it, where the
/// new-tab page's recent-searches list used to be — an empty query shows
/// the recents, typing completes through books, chapters and verses.
/// Enter (or a click) opens the highlighted row as a study tab — the
/// session records it in the space's recents. Enter matches nothing? It is
/// a no-op: the query must be corrected, bad spellings never become tabs.
class PassageSearch extends ConsumerStatefulWidget {
  const PassageSearch({
    super.key,
    required this.compact,
    this.autofocus = false,
    this.emptyHint,
    this.initialQuery,
    this.onQueryChanged,
    this.onSelect,
    this.onEscape,
  });

  final bool compact;
  final bool autofocus;

  /// Shown when no selectable row is on offer — an empty query with no
  /// history, or a query that matches nothing.
  final String? emptyHint;

  /// The query the field starts with — the stored new-tab query, so a
  /// returning page shows the results that were on screen before.
  final String? initialQuery;

  /// Reports the query as the user types it (and on submit), so the host
  /// can store it and restore the results later. Never called for
  /// programmatic seeding.
  final ValueChanged<String>? onQueryChanged;

  /// Called instead of opening a study tab when a row is chosen — the
  /// search-overlay path, where the host decides what the choice does.
  /// Null means the default: open the anchor as a study tab.
  final void Function(SearchSuggestion suggestion)? onSelect;

  /// Called when the field sees Escape. Null means the default: unfocus.
  final VoidCallback? onEscape;

  @override
  ConsumerState<PassageSearch> createState() => _PassageSearchState();
}

class _PassageSearchState extends ConsumerState<PassageSearch> {
  static const _debounceDuration = Duration(milliseconds: 125);

  final _controller = TextEditingController();
  final _focus = FocusNode();

  Timer? _debounceTimer;
  String _debouncedQuery = '';

  /// Keyboard position among the selectable rows; hint lines are skipped.
  /// Always starts at the first selectable row when a query resolves, so
  /// Enter/clickless keyboard use lands on the best match, not wherever
  /// the pointer happened to rest (issue #12).
  int _highlight = 0;

  /// Whether the pointer has actually moved since the current results
  /// appeared. A row under a stationary cursor fires hover on mount and
  /// would steal the keyboard highlight before the reader types.
  bool _pointerMoved = false;

  @override
  void initState() {
    super.initState();
    final seeded = widget.initialQuery ?? '';
    _debouncedQuery = seeded;
    if (seeded.isNotEmpty) _controller.text = seeded;
    _controller.addListener(_onText);
    _focus.addListener(_onFocus);
    // Cmd/Ctrl+L (issue #12): when the bar is absent (new-tab page) this
    // inline field is the mounted search, so it takes the focus request,
    // selecting any existing text for overwrite.
    ref.listenManual<int>(searchFocusRequestProvider, (prev, next) {
      if (prev == next) return;
      _focus.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.removeListener(_onText);
    _focus.removeListener(_onFocus);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _isDebouncing =>
      _controller.text.isNotEmpty && _debouncedQuery != _controller.text;

  /// The selectable rows for the current query, read live so keyboard
  /// events always act on what the page shows.
  List<SearchSuggestion> get _selectable {
    if (_isDebouncing) return const <SearchSuggestion>[];
    return (ref.read(searchSuggestionsProvider(_debouncedQuery)).value ??
            const <SearchSuggestion>[])
        .where((row) => row.anchor != null)
        .toList();
  }

  void _onFocus() => setState(() {});

  void _onText() {
    _highlight = 0;
    _pointerMoved = false;
    final text = _controller.text;
    widget.onQueryChanged?.call(text);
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
    widget.onQueryChanged?.call(value);

    final sub = ref.listenManual<AsyncValue<List<SearchSuggestion>>>(
      searchSuggestionsProvider(value),
      (prev, next) {},
    );
    try {
      final rows = await ref.read(searchSuggestionsProvider(value).future);
      final selectable = rows.where((row) => row.anchor != null).toList();
      if (selectable.isNotEmpty) {
        _submit(selectable[min(_highlight, selectable.length - 1)]);
      }
    } catch (_) {
      // Query resolved to nothing valid.
    } finally {
      sub.close();
    }
  }

  void _submit(SearchSuggestion suggestion) {
    if (widget.onSelect != null) {
      widget.onSelect!(suggestion);
      return;
    }
    final anchor = suggestion.anchor;
    if (anchor == null) return;
    ref.read(studySessionProvider.notifier).openTab(anchor);
    // A reference clears the stored new-tab query once it has opened —
    // the page returns fresh. Keyword searches keep theirs: their results
    // are the page the user left.
    if (!suggestion.fromKeywordSearch) widget.onQueryChanged?.call('');
    final verse = anchor.location?.verse;
    // A verse reference does double duty: the chapter opens seated at the
    // verse, and the opened tab's own panel lines the verse up across
    // every installed translation — exactly when more than one is
    // installed.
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
      if (widget.onEscape != null) {
        widget.onEscape!();
      } else {
        _focus.unfocus();
      }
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
    // Watching (not just reading) keeps the rows live while history
    // records in the background. unwrapPrevious: a fresh query must not
    // inherit rows from anywhere, and the empty hint shows only once the
    // rows have resolved — never as a flash in front of a load.
    final rows = _isDebouncing
        ? const AsyncValue<List<SearchSuggestion>>.loading()
        : ref
              .watch(searchSuggestionsProvider(_debouncedQuery))
              .unwrapPrevious();
    final suggestions = _isDebouncing
        ? const <SearchSuggestion>[]
        : (rows.value ?? const <SearchSuggestion>[]);
    final selectable = suggestions.where((row) => row.anchor != null).length;
    if (_highlight >= selectable) {
      // A shrunk result set resets to the first row rather than landing
      // on the last one.
      _highlight = 0;
    }

    return Focus(
      canRequestFocus: false,
      onKeyEvent: _handleKey,
      child: Listener(
        // Deliberate pointer movement arms hover-to-highlight; a cursor
        // merely resting over a freshly mounted row does not.
        onPointerMove: (_) => _pointerMoved = true,
        // The field stays pinned while everything under it — results,
        // recents, favourites — scrolls in the window's remaining height, so
        // the search bar is always in view.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildField(context, p, _focus.hasFocus),
            SizedBox(height: widget.compact ? 10 : 18),
            Expanded(
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SuggestionList(
                      suggestions: suggestions,
                      highlight: _highlight,
                      compact: widget.compact,
                      onSelect: _submit,
                      onHover: (index) {
                        // Hover arms only after deliberate pointer movement
                        // (see _pointerMoved): a cursor resting over a
                        // fresh row must not steal the keyboard highlight.
                        if (!_pointerMoved) return;
                        setState(() => _highlight = index);
                      },
                      emptyHint: (!_isDebouncing && rows.hasValue)
                          ? widget.emptyHint
                          : null,
                    ),
                    // At rest (empty query) the page surfaces the user's
                    // favourites below the recents; typing makes the search
                    // results the page.
                    if (_controller.text.isEmpty)
                      FavouritesSection(compact: widget.compact),
                    SizedBox(height: widget.compact ? 32 : 48),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(BuildContext context, ShadColorScheme p, bool focused) {
    final compact = widget.compact;
    final border = ShadBorder.fromBorderSide(
      ShadBorderSide(color: focused ? p.ring : p.border, width: 1),
      radius: BorderRadius.circular(5),
    );
    return ShadInput(
      key: const ValueKey('new-tab-search-field'),
      controller: _controller,
      focusNode: _focus,
      autofocus: widget.autofocus,
      onSubmitted: _onSubmitted,
      onPressedOutside: (_) => _focus.unfocus(),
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
          ? const ShortcutHint('↵', bordered: true)
          : null,
      gap: compact ? 10 : 14,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 13,
      ),
      decoration: ShadDecoration(
        color: Colors.transparent,
        border: border,
        focusedBorder: border,
        disableSecondaryBorder: true,
      ),
    );
  }
}
