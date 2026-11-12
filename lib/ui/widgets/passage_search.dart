import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/search_suggestion.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';
import 'favourites_section.dart';
import 'shortcut_hint.dart';

/// The passage search field with its results inline below it, where the
/// new-tab page's recent-searches list used to be — an empty query shows
/// the recents, typing completes through books, chapters and verses.
/// Enter (or a click) opens the highlighted row as a study tab and records
/// it in the search history. Enter matches nothing? It is a no-op: the
/// query must be corrected, bad spellings never become tabs.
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
  int _highlight = 0;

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
    unawaited(ref.read(searchHistoryProvider.notifier).record(anchor));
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
    final p = ReadingPalette.of(context);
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
      _highlight = selectable == 0 ? 0 : selectable - 1;
    }

    return Focus(
      canRequestFocus: false,
      onKeyEvent: _handleKey,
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
    );
  }

  Widget _buildField(BuildContext context, ReadingPalette p, bool focused) {
    final compact = widget.compact;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: focused ? ReadingPalette.focus : p.line),
        borderRadius: BorderRadius.circular(5),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 13,
      ),
      child: Row(
        children: [
          Icon(
            Icons.search,
            size: compact ? 15 : 18,
            color: focused ? p.ink : p.muted,
          ),
          SizedBox(width: compact ? 10 : 14),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              style: TextStyle(
                fontSize: compact ? 10 : 12,
                height: 1.5,
                color: p.ink,
              ),
              cursorColor: p.muted,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Go to a passage or search your books',
                hintStyle: TextStyle(
                  fontSize: compact ? 10 : 12,
                  height: 1.5,
                  color: p.muted,
                ),
              ),
              onSubmitted: _onSubmitted,
              onTapOutside: (_) => _focus.unfocus(),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            const ShortcutHint('↵', bordered: true),
          ],
        ],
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
              if (!hovering) return;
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
    final p = ReadingPalette.of(context);
    return TextButton(
      onPressed: widget.onSelect,
      onHover: widget.onHover,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 12 : 24,
          vertical: widget.compact ? 8 : 12,
        ),
        backgroundColor: widget.highlighted
            ? (p.dark
                  ? Colors.white.withValues(alpha: .07)
                  : Colors.black.withValues(alpha: .05))
            : null,
        shape: const RoundedRectangleBorder(),
        alignment: Alignment.centerLeft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.suggestion.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: widget.compact ? 11 : 12,
              fontWeight: FontWeight.w500,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.suggestion.detail,
            style: TextStyle(fontSize: widget.compact ? 9 : 10, color: p.muted),
          ),
        ],
      ),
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
    final p = ReadingPalette.of(context);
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
          color: p.muted,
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
    final p = ReadingPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 12 : 24, 4, compact ? 12 : 24, 0),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, height: 1.7, color: p.muted),
      ),
    );
  }
}
