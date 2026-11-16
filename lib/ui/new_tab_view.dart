import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/search_suggestion.dart';
import '../state/shell_state.dart';
import 'config/layout.dart';
import 'widgets/passage_search.dart';

/// The empty-tab page: the passage search with its results inline, where
/// the recent-searches list used to be — an empty query shows the recents.
/// With [storeQuery] (the page itself), the query is stored in
/// [newTabQueryProvider], so returning restores what was on screen until
/// the field is cleared or a reference opens; the search overlay passes
/// false — it starts empty every time and writes nothing.
///
/// The search field is pinned and the content beneath it scrolls within
/// the window's remaining height, so the search bar is always in view.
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
    this.storeQuery = true,
  });
  final bool compact;

  /// Whether the search field takes focus on mount; defaults to desktop
  /// pages only (the overlay passes true explicitly).
  final bool? autofocus;

  /// Receives a chosen row instead of the default open-a-tab behavior.
  final void Function(SearchSuggestion suggestion)? onSelect;

  /// Handed to the search field's Escape key; null unfocuses the field.
  final VoidCallback? onEscape;

  /// Whether typing is stored in [newTabQueryProvider]; the overlay's
  /// in-tab search passes false — its queries are its own, session to
  /// session.
  final bool storeQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spaceId = ref.watch(activeSpaceIdProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ReadingLayout.pageGutter(compact),
        compact ? 40 : 88,
        ReadingLayout.pageGutter(compact),
        0,
      ),
      // Top-anchored: the field holds its place at the top of the window
      // while the content under it scrolls.
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: PassageSearch(
            // The field seeds its text once, when it is built: the key
            // makes each space's page a field of its own, seeded with
            // that space's draft.
            key: ValueKey(spaceId),
            compact: compact,
            autofocus: autofocus ?? !compact,
            emptyHint: 'Try John 1:1   or   “in the beginning”',
            initialQuery: storeQuery
                ? ref.read(activeNewTabQueryProvider)
                : null,
            onQueryChanged: storeQuery
                ? (query) =>
                      ref.read(newTabQueryProvider.notifier).set(spaceId, query)
                : null,
            onSelect: onSelect,
            onEscape: onEscape,
          ),
        ),
      ),
    );
  }
}
