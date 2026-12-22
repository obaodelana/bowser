import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../models/search_suggestion.dart';
import '../state/shell_state.dart';
import 'config/layout.dart';
import 'widgets/favourites_section.dart';
import 'widgets/passage_row.dart';
import 'widgets/suggestion_list.dart';

/// The empty-tab start page (issues #27 & #34): wordmark header, monochrome
/// bookmark pills for favourites (Option B), and a quiet grouped card for
/// recent reading beneath the shared browser bar. Search lives in the bar's
/// omnibox (`ReadingSearchField`) so there is one search input and one
/// `Cmd/Ctrl+L` target across the whole shell.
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
    final p = ShadTheme.of(context).colorScheme;
    final spaceName = ref.watch(
      studySessionProvider.select((library) => library.space.name),
    );
    final hasFavourites = ref.watch(
      favouritesProvider.select((favs) => favs.isNotEmpty),
    );
    final rows = ref.watch(searchSuggestionsProvider('')).unwrapPrevious();
    final suggestions = rows.value ?? const <SearchSuggestion>[];
    final recents = suggestions.where((s) => s.anchor != null).toList();
    final hasRecents = recents.isNotEmpty;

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
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BrandHeader(compact: compact, spaceName: spaceName),
                SizedBox(height: compact ? 22 : 32),
                if (hasFavourites) ...[
                  FavouritesSection(compact: compact),
                  SizedBox(height: compact ? 22 : 28),
                ],
                if (hasRecents) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Continue reading',
                      style: TextStyle(
                        fontFamily: 'Chrome',
                        fontSize: compact ? 9 : 10,
                        letterSpacing: 1.2,
                        color: p.mutedForeground,
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.popover,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < recents.length; i++) ...[
                            if (i > 0)
                              Divider(height: 1, thickness: 1, color: p.border),
                            PassageRow(
                              title: recents[i].label,
                              subtitle: recents[i].detail,
                              bookId: recents[i].anchor!.location?.bookId,
                              kind: recents[i].anchor!.kind,
                              compact: compact,
                              onPressed: () => _open(ref, recents[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ] else if (rows.hasValue) ...[
                  SuggestionList(
                    suggestions: suggestions,
                    highlight: -1,
                    compact: compact,
                    onSelect: (suggestion) => _open(ref, suggestion),
                    onHover: (_) {},
                    emptyHint: 'Try John 1:1   or   “in the beginning”',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.compact, required this.spaceName});

  final bool compact;
  final String spaceName;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final wordmark = Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'bowser'),
          TextSpan(
            text: '.',
            style: TextStyle(color: p.mutedForeground),
          ),
        ],
      ),
      textAlign: compact ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontFamily: 'Reading',
        fontSize: compact ? 26 : 32,
        letterSpacing: -1.4,
        color: p.foreground,
      ),
    );

    if (compact) return wordmark;

    return Column(
      children: [
        wordmark,
        const SizedBox(height: 4),
        Text(
          '$spaceName · Quiet study',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Chrome',
            fontSize: 12,
            color: p.mutedForeground,
          ),
        ),
      ],
    );
  }
}
