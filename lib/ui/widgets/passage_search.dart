import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/search_suggestion.dart';
import '../../state/shell_state.dart';
import 'favourites_section.dart';
import 'quiet_row_button.dart';
import 'shortcut_hint.dart';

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
    // Clamp, never wrap: arrow-up on the first row (or arrow-down on the
    // last) stays put. Wrapping to the opposite end made keyboard-only
    // navigation jump unexpectedly (issue #12).
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _highlight = min(_highlight + 1, count - 1));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _highlight = max(_highlight - 1, 0));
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._buildResults(
                      suggestions,
                      selectable,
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
      trailing: compact ? null : const ShortcutHint('↵', bordered: true),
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

  /// The rows under the field: suggestions and hint lines, plus the page's
  /// fallback copy when the query resolved to nothing selectable. They stay
  /// mounted whatever the field's focus does, so a row's pointer-down
  /// cannot unmount it and cancel the press.
  List<Widget> _buildResults(
    List<SearchSuggestion> suggestions,
    int selectable, {
    String? emptyHint,
  }) {
    final rows = <Widget>[];
    var selectableIndex = 0;
    for (final suggestion in suggestions) {
      if (suggestion.anchor == null) {
        rows.add(_HintRow(suggestion: suggestion, compact: widget.compact));
      } else {
        rows.add(
          _SuggestionRow(
            suggestion: suggestion,
            compact: widget.compact,
            highlighted: selectableIndex == _highlight,
            onSelect: () => _submit(suggestion),
            onHover: (hovering) {
              if (!hovering || !_pointerMoved) return;
              setState(() => _highlight = selectableIndex);
            },
          ),
        );
        selectableIndex++;
      }
    }
    if (selectable == 0 && emptyHint != null) {
      rows.add(_EmptyHint(text: emptyHint, compact: widget.compact));
    }
    return rows;
  }
}

class _SuggestionRow extends StatefulWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.compact,
    required this.highlighted,
    required this.onSelect,
    required this.onHover,
  });

  final SearchSuggestion suggestion;
  final bool compact;
  final bool highlighted;
  final VoidCallback onSelect;
  final ValueChanged<bool> onHover;

  @override
  State<_SuggestionRow> createState() => _SuggestionRowState();
}

class _SuggestionRowState extends State<_SuggestionRow> {
  /// Keyboard navigation must stay usable past the page's scroll fold: a
  /// newly highlighted row scrolls itself into view.
  @override
  void didUpdateWidget(_SuggestionRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.highlighted || oldWidget.highlighted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 80),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return QuietRowButton(
      title: widget.suggestion.label,
      detail: widget.suggestion.detail,
      compact: widget.compact,
      highlighted: widget.highlighted,
      onHover: widget.onHover,
      onPressed: widget.onSelect,
    );
  }
}

/// A non-selectable line: out-of-range bounds and no-match notices. Enter
/// never lands here — hint rows are skipped by the keyboard and clicks.
class _HintRow extends StatelessWidget {
  const _HintRow({required this.suggestion, required this.compact});

  final SearchSuggestion suggestion;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 24,
        vertical: compact ? 7 : 10,
      ),
      child: Text(
        suggestion.detail,
        style: TextStyle(
          fontSize: compact ? 9 : 10,
          fontStyle: FontStyle.italic,
          color: p.mutedForeground,
        ),
      ),
    );
  }
}

/// The page's fallback line for a query with nothing selectable — the
/// 'Try John 1:1' copy of the fresh new-tab state.
class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text, required this.compact});

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 12 : 24, 4, compact ? 12 : 24, 0),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, height: 1.7, color: p.mutedForeground),
      ),
    );
  }
}
