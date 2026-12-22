import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/search_suggestion.dart';
import '../state/shell_state.dart';
import 'config/layout.dart';
import 'widgets/favourites_section.dart';
import 'widgets/suggestion_list.dart';

/// The empty-tab start page: recents and favourites in a quiet centered
/// column beneath the shared browser bar (issue #34). Search lives in the
/// bar's omnibox (`ReadingSearchField`) so there is one search input and
/// one `Cmd/Ctrl+L` target across the whole shell.
class NewTabView extends ConsumerWidget {
  const NewTabView({super.key, required this.compact});
  final bool compact;

  void _open(WidgetRef ref, SearchSuggestion suggestion) {
    final anchor = suggestion.anchor;
    if (anchor == null) return;
    ref.read(studySessionProvider.notifier).openTab(anchor);
    final verse = anchor.location?.verse;
    if (verse != null && verse > 1) {
      final tab = ref.read(activeTabProvider);
      if (tab != null) {
        ref.read(tabPanelProvider.notifier).open(tab.uuid, const VersePanel());
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(searchSuggestionsProvider('')).unwrapPrevious();
    final suggestions = rows.value ?? const <SearchSuggestion>[];
    return SizedBox.expand(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          ReadingLayout.pageGutter(compact),
          compact ? 24 : 56,
          ReadingLayout.pageGutter(compact),
          compact ? 32 : 48,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SuggestionList(
                  suggestions: suggestions,
                  highlight: -1,
                  compact: compact,
                  onSelect: (suggestion) => _open(ref, suggestion),
                  onHover: (_) {},
                  emptyHint: rows.hasValue
                      ? 'Try John 1:1   or   “in the beginning”'
                      : null,
                ),
                FavouritesSection(compact: compact),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
