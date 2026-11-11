import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/search_suggestion.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';
import 'shortcut_hint.dart';

/// The live passage search field. Typing a reference opens a completion menu
/// — recent chapters when the query is empty, then books, chapters and
/// verses; Enter (or a click) opens the highlighted row as a study tab and
/// records it in the search history. Enter matches nothing? It is a no-op:
/// the query must be corrected, bad spellings never become tabs.
///
/// The menu opens below the new-tab field and above the reading-page bottom
/// field, per `newTab`.
class PassageSearch extends ConsumerStatefulWidget {
  const PassageSearch({
    super.key,
    required this.compact,
    this.newTab = false,
    this.autofocus = false,
  });

  final bool compact;

  /// Whether this is the centered new-tab field (menu opens below it).
  final bool newTab;
  final bool autofocus;

  @override
  ConsumerState<PassageSearch> createState() => _PassageSearchState();
}

class _PassageSearchState extends ConsumerState<PassageSearch> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  double _fieldWidth = 0;

  /// Keyboard position among the selectable rows; hint lines are skipped.
  int _highlight = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _focus.removeListener(_onFocus);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The selectable rows for the current query, read live so keyboard
  /// events always act on what the menu shows.
  List<SearchSuggestion> get _selectable => ref
      .read(searchSuggestionsProvider(_controller.text))
      .where((row) => row.anchor != null)
      .toList();

  void _onFocus() {
    if (_focus.hasFocus) {
      if (ref.read(searchSuggestionsProvider(_controller.text)).isNotEmpty) {
        _portal.show();
      }
    } else if (_portal.isShowing) {
      _portal.hide();
    }
    setState(() {});
  }

  void _onText() {
    _highlight = 0;
    if (_focus.hasFocus) {
      final rows = ref.read(searchSuggestionsProvider(_controller.text));
      if (rows.isNotEmpty && !_portal.isShowing) {
        _portal.show();
      } else if (rows.isEmpty && _portal.isShowing) {
        _portal.hide();
      }
    }
    setState(() {});
  }

  void _onSubmitted(String value) {
    final selectable = _selectable;
    if (selectable.isEmpty) return;
    _submit(selectable[min(_highlight, selectable.length - 1)]);
  }

  void _submit(SearchSuggestion suggestion) {
    final anchor = suggestion.anchor;
    if (anchor == null) return;
    ref.read(studySessionProvider.notifier).openTab(anchor);
    ref.read(searchHistoryProvider.notifier).record(anchor);
    _controller.clear();
    _focus.unfocus();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_portal.isShowing) {
        _portal.hide();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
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
    final focused = _focus.hasFocus;
    // Watching (not just reading) keeps hit counts live while the menu is
    // open and history records in the background.
    final suggestions = ref.watch(searchSuggestionsProvider(_controller.text));
    final selectable = suggestions.where((row) => row.anchor != null).length;
    if (_highlight >= selectable) {
      _highlight = selectable == 0 ? 0 : selectable - 1;
    }

    return CompositedTransformTarget(
      link: _link,
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: _handleKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _fieldWidth = constraints.maxWidth;
            return OverlayPortal(
              controller: _portal,
              overlayChildBuilder: _buildMenu,
              child: _buildField(context, p, focused),
            );
          },
        ),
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
            ShortcutHint(
              widget.newTab ? '↵' : '${shortcutModifier(context)} K',
              bordered: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    final p = ReadingPalette.of(context);
    final suggestions = ref.watch(searchSuggestionsProvider(_controller.text));
    var selectableIndex = 0;
    return Positioned(
      width: max(_fieldWidth, 280),
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: widget.newTab
            ? Alignment.bottomCenter
            : Alignment.topCenter,
        followerAnchor: widget.newTab
            ? Alignment.topCenter
            : Alignment.bottomCenter,
        offset: Offset(0, widget.newTab ? 6 : -6),
        // Part of the field's tap region: a row's pointer-down must not
        // unfocus the field and unmount the menu before the press lands,
        // or the tap is cancelled and the row never opens.
        child: TextFieldTapRegion(
          child: Material(
            type: MaterialType.card,
            color: p.menu,
            elevation: 3,
            shadowColor: Colors.black.withValues(alpha: .3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
              side: BorderSide(color: p.line),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final suggestion in suggestions)
                      if (suggestion.anchor == null)
                        _HintRow(
                          suggestion: suggestion,
                          compact: widget.compact,
                        )
                      else
                        _SuggestionRow(
                          suggestion: suggestion,
                          compact: widget.compact,
                          highlighted: selectableIndex == _highlight,
                          onSelect: () => _submit(suggestion),
                          onHover: (hovering) {
                            if (!hovering) return;
                            setState(() => _highlight = selectableIndex++);
                          },
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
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
  /// Keyboard and hover navigation must stay usable past the menu's
  /// scroll fold: a newly highlighted row scrolls itself into view.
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
          vertical: widget.compact ? 7 : 10,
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
