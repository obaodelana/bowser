import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/search_suggestion.dart';
import 'icons/book_icon.dart';
import 'quiet_row_button.dart';

/// The shared result rows for passage search: selectable suggestion rows
/// (label over detail, keyboard-highlightable), non-selectable hint lines,
/// and the empty-state fallback copy.
///
/// Both hosts render through this one list — the new-tab page's inline
/// results and the browser bar's anchored popover — so ordering, highlight
/// and hover behaviour cannot drift between them (issue #12). Rows stay
/// mounted while the host is open; hosts must never unmount the list on
/// focus loss, or a row under the pointer can vanish mid-press.
class SuggestionList extends StatelessWidget {
  const SuggestionList({
    super.key,
    required this.suggestions,
    required this.highlight,
    required this.compact,
    required this.onSelect,
    required this.onHover,
    this.emptyHint,
  });

  final List<SearchSuggestion> suggestions;

  /// Index among *selectable* rows (hints are skipped by the keyboard).
  final int highlight;
  final bool compact;
  final ValueChanged<SearchSuggestion> onSelect;

  /// Reports hover over a selectable row by its selectable index. Hosts
  /// gate this (deliberate pointer movement only) — see PassageSearch.
  final ValueChanged<int> onHover;

  /// Shown when there is no selectable row and [suggestions] resolved.
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var selectableIndex = 0;
    for (final suggestion in suggestions) {
      if (suggestion.anchor == null) {
        rows.add(HintRow(suggestion: suggestion, compact: compact));
      } else {
        final index = selectableIndex;
        rows.add(
          SuggestionRow(
            suggestion: suggestion,
            compact: compact,
            highlighted: index == highlight,
            onSelect: () => onSelect(suggestion),
            onHover: (hovering) {
              if (hovering) onHover(index);
            },
          ),
        );
        selectableIndex++;
      }
    }
    if (selectableIndex == 0 && emptyHint != null) {
      rows.add(EmptyHint(text: emptyHint!, compact: compact));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}

/// One selectable suggestion row. Scrolls itself into view when the
/// keyboard highlight lands on it, so keyboard navigation stays usable
/// past the host's scroll fold.
class SuggestionRow extends StatefulWidget {
  const SuggestionRow({
    super.key,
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
  State<SuggestionRow> createState() => _SuggestionRowState();
}

class _SuggestionRowState extends State<SuggestionRow> {
  @override
  void didUpdateWidget(SuggestionRow oldWidget) {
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
    final anchor = widget.suggestion.anchor;
    return QuietRowButton(
      title: widget.suggestion.label,
      detail: widget.suggestion.detail,
      compact: widget.compact,
      highlighted: widget.highlighted,
      onHover: widget.onHover,
      onPressed: widget.onSelect,
      leading: anchor == null
          ? null
          : BookIcon(
              bookId: anchor.location?.bookId,
              kind: anchor.kind,
              size: widget.compact ? 15 : 16,
            ),
    );
  }
}

/// A non-selectable line: out-of-range bounds and no-match notices. Enter
/// never lands here — hint rows are skipped by the keyboard and clicks.
class HintRow extends StatelessWidget {
  const HintRow({super.key, required this.suggestion, required this.compact});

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

/// The fallback line for a query with nothing selectable — the
/// 'Try John 1:1' copy of the fresh new-tab state.
class EmptyHint extends StatelessWidget {
  const EmptyHint({super.key, required this.text, required this.compact});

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
