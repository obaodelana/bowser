// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../models/search_suggestion.dart';
import '../state/shell_state.dart';
import 'config/layout.dart';
import 'sidebar/study_space_switcher.dart';
import 'widgets/favourites_section.dart';
import 'widgets/passage_row.dart';
import 'widgets/suggestion_list.dart';

/// The empty-tab start page (issues #27 & #34): subtle serif study-space
/// dropdown header, monochrome bookmark pills for favourites (Option B),
/// and a quiet grouped card of shared [PassageRow] items for recent reading
/// beneath the shared browser bar. Search lives in the bar's omnibox
/// (`ReadingSearchField`) so there is one search input and one `Cmd/Ctrl+L`
/// target across the whole shell.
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
    final session = ref.watch(studySessionProvider);
    final notifier = ref.read(studySessionProvider.notifier);
    final hasFavourites = ref.watch(
      favouritesProvider.select((favs) => favs.isNotEmpty),
    );
    final rows = ref.watch(searchSuggestionsProvider('')).unwrapPrevious();
    final suggestions = rows.value ?? const <SearchSuggestion>[];
    final recents = suggestions.where((s) => s.anchor != null).toList();
    final hasRecents = recents.isNotEmpty;

    return SizedBox.expand(
      child: SingleChildScrollView(
        primary: false,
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
                Align(
                  alignment: compact ? Alignment.centerLeft : Alignment.center,
                  child: StudySpaceSwitcher(
                    compact: compact,
                    spaces: session.spaces,
                    selectedSpaceId: session.activeSpaceId,
                    onSelected: notifier.selectSpace,
                    onCreate: notifier.createSpace,
                    onRename: notifier.renameSpace,
                    onDelete: notifier.deleteSpace,
                    triggerBuilder: (context, selected, toggle) => Tooltip(
                      message: 'Change study space',
                      waitDuration: const Duration(milliseconds: 500),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: toggle,
                          borderRadius: BorderRadius.circular(8),
                          hoverColor: p.accent,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    selected?.name ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Reading',
                                      fontSize: compact ? 26 : 32,
                                      letterSpacing: -0.8,
                                      color: p.foreground,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  size: compact ? 18 : 20,
                                  color: p.mutedForeground,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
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
