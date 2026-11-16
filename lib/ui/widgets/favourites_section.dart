import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../../state/shell_state.dart';
import 'quiet_row_button.dart';

/// The new-tab page's favourites strip: the user's saved chapters below the
/// recent searches, with 'View all' handing the full listing to the right
/// panel. Hidden while the query is anything but empty — typing makes the
/// search results the page; at rest the workspace surfaces.
class FavouritesSection extends ConsumerWidget {
  const FavouritesSection({super.key, required this.compact});

  final bool compact;

  /// How many favourites preview here before 'View all' takes over.
  static const previewRows = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final favourites = ref.watch(favouritesProvider);
    if (favourites.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: compact ? 18 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 24,
              vertical: 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Favourites',
                    style: TextStyle(
                      fontSize: compact ? 9 : 10,
                      letterSpacing: 1.2,
                      color: p.mutedForeground,
                    ),
                  ),
                ),
                ShadButton.ghost(
                  onPressed: () => ref
                      .read(tabPanelProvider.notifier)
                      .open(newTabPanelKey, const FavouritesPanel()),
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  foregroundColor: p.mutedForeground,
                  hoverForegroundColor: p.mutedForeground,
                  hoverBackgroundColor: p.accent,
                  child: Text(
                    'View all',
                    style: TextStyle(
                      fontSize: compact ? 9 : 10,
                      color: p.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final favourite in favourites.take(previewRows))
            _FavouriteRow(favourite: favourite, compact: compact),
        ],
      ),
    );
  }
}

class _FavouriteRow extends ConsumerWidget {
  const _FavouriteRow({required this.favourite, required this.compact});

  final StudyTab favourite;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return QuietRowButton(
      title: favourite.title,
      // The translation id, like every other row — the chapter reads
      // through whichever translation the tab opens in.
      detail: favourite.resourceId.toUpperCase(),
      compact: compact,
      onPressed: () {
        ref.read(studySessionProvider.notifier).openTab(favourite);
        unawaited(
          ref.read(spaceRecordsProvider.notifier).recordSearch(favourite),
        );
      },
    );
  }
}
