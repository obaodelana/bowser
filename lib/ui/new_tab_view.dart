import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/search_suggestion.dart';
import '../state/shell_state.dart';
import 'config/layout.dart';
import 'widgets/passage_search.dart';

/// The empty-tab page: the passage search with its results inline, where
/// the recent-searches list used to be — an empty query shows the recents.
/// The query is stored in [newTabQueryProvider], so returning to the page
/// restores what was on screen, results included, until the field is
/// cleared.
///
/// When [onSelect] is set (the search-overlay path), a chosen row is handed
/// to the host instead of opening a study tab.
class NewTabView extends ConsumerWidget {
  const NewTabView({
    super.key,
    required this.compact,
    this.autofocus,
    this.onSelect,
    this.onEscape,
  });
  final bool compact;

  /// Whether the search field takes focus on mount; defaults to desktop
  /// pages only (the overlay passes true explicitly).
  final bool? autofocus;

  /// Receives a chosen row instead of the default open-a-tab behavior.
  final void Function(SearchSuggestion suggestion)? onSelect;

  /// Handed to the search field's Escape key; null unfocuses the field.
  final VoidCallback? onEscape;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              ReadingLayout.pageGutter(compact),
              compact ? 40 : 88,
              ReadingLayout.pageGutter(compact),
              48,
            ),
            // Top-anchored, not centered: the field holds its place while
            // results appear, and the page overflows into a scroll.
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PassageSearch(
                      compact: compact,
                      autofocus: autofocus ?? !compact,
                      emptyHint: 'Try John 1:1   or   “in the beginning”',
                      initialQuery: ref.read(newTabQueryProvider),
                      onQueryChanged: (query) =>
                          ref.read(newTabQueryProvider.notifier).set(query),
                      onSelect: onSelect,
                      onEscape: onEscape,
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
