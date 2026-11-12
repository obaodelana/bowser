import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';

/// The right panel bar: special cases beside the reading surface — never
/// ordinary navigation. Today it carries the favourites listing opened by
/// the new-tab page's 'View all', and a verse read across every installed
/// translation.
///
/// Dumb about layout: the host decides whether it is a desktop column or a
/// compact full-screen surface; the panel just fills the space it is given.
class RightPanel extends ConsumerWidget {
  const RightPanel({super.key, required this.compact, this.onAfterNavigate});

  final bool compact;

  /// Called after an in-panel navigation, so a compact host can dismiss
  /// its overlay; the desktop column ignores it.
  final VoidCallback? onAfterNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final request = ref.watch(rightPanelProvider);
    if (request == null) return const SizedBox.shrink();
    final (title, subtitle) = switch (request) {
      FavouritesPanel() => ('Favourites', 'Chapters you saved'),
      VersePanel(:final anchor) => (
        '${anchor.title}:${anchor.location?.verse}',
        'In your installed translations',
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(left: BorderSide(color: p.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 20 : 24,
              compact ? 24 : 28,
              compact ? 12 : 16,
              16,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subtitle.toUpperCase(),
                        style: TextStyle(
                          fontSize: compact ? 8 : 9,
                          letterSpacing: 1.7,
                          height: 1.6,
                          color: p.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Reading',
                          fontSize: compact ? 22 : 26,
                          letterSpacing: -.7,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close panel',
                  onPressed: () =>
                      ref.read(rightPanelProvider.notifier).close(),
                  icon: const Icon(Icons.close, size: 16),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(36, 36),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: p.line),
          Expanded(
            child: switch (request) {
              FavouritesPanel() => _FavouritesList(
                compact: compact,
                onAfterNavigate: onAfterNavigate,
              ),
              VersePanel(:final anchor) => _VerseList(
                anchor: anchor,
                compact: compact,
                onAfterNavigate: onAfterNavigate,
              ),
            },
          ),
        ],
      ),
    );
  }
}

void _openAnchor(WidgetRef ref, StudyTab anchor) {
  ref.read(studySessionProvider.notifier).openTab(anchor);
}

class _FavouritesList extends ConsumerWidget {
  const _FavouritesList({required this.compact, this.onAfterNavigate});

  final bool compact;
  final VoidCallback? onAfterNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final favourites = ref.watch(favouritesProvider);
    if (favourites.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(compact ? 20 : 24),
        child: Text(
          'No favourites yet. The heart under a chapter saves it here.',
          style: TextStyle(fontSize: 10, height: 1.8, color: p.muted),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 12 : 16,
      ),
      itemCount: favourites.length,
      itemBuilder: (context, index) {
        final favourite = favourites[index];
        final title = ref
            .watch(translationTitleForProvider(favourite.resourceId))
            .value;
        return _PanelRow(
          compact: compact,
          title: favourite.title,
          detail: title ?? favourite.resourceId.toUpperCase(),
          favoured: true,
          onOpen: () {
            _openAnchor(ref, favourite);
            onAfterNavigate?.call();
          },
          onRemove: () =>
              ref.read(favouritesProvider.notifier).toggle(favourite),
        );
      },
    );
  }
}

class _VerseList extends ConsumerWidget {
  const _VerseList({
    required this.anchor,
    required this.compact,
    this.onAfterNavigate,
  });

  final StudyTab anchor;
  final bool compact;
  final VoidCallback? onAfterNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final rows = ref.watch(versesAcrossTranslationsProvider(anchor));
    return rows.when(
      skipLoadingOnReload: true,
      data: (translations) => ListView.builder(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 20 : 24,
          vertical: compact ? 16 : 20,
        ),
        itemCount: translations.length,
        itemBuilder: (context, index) {
          final verse = translations[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        verse.resourceId.toUpperCase(),
                        style: TextStyle(
                          fontSize: compact ? 9 : 10,
                          letterSpacing: .8,
                          color: p.muted,
                        ),
                      ),
                    ),
                    Text(
                      verse.label,
                      style: TextStyle(
                        fontSize: compact ? 9 : 10,
                        fontFamily: 'Chrome',
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  verse.text ?? 'Not carried in this translation.',
                  style: TextStyle(
                    fontFamily: verse.carried ? 'Reading' : 'Chrome',
                    fontSize: compact ? 13 : 14,
                    height: 1.7,
                    fontStyle: verse.carried
                        ? FontStyle.normal
                        : FontStyle.italic,
                    color: verse.carried ? p.ink : p.muted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
      loading: () => Padding(
        padding: EdgeInsets.all(compact ? 20 : 24),
        child: Text('Loading…', style: TextStyle(fontSize: 11, color: p.muted)),
      ),
      error: (_, _) => Padding(
        padding: EdgeInsets.all(compact ? 20 : 24),
        child: Text(
          'This verse could not be read.',
          style: TextStyle(fontSize: 10, color: p.muted),
        ),
      ),
    );
  }
}

/// One panel row: a title, its translation line, and for favourites a
/// heart that removes them right here.
class _PanelRow extends ConsumerWidget {
  const _PanelRow({
    required this.compact,
    required this.title,
    required this.detail,
    required this.onOpen,
    required this.onRemove,
    this.favoured = false,
  });

  final bool compact;
  final bool favoured;
  final String title;
  final String detail;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: onOpen,
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: compact ? 10 : 12,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 3),
                  Text(detail, style: TextStyle(fontSize: 10, color: p.muted)),
                ],
              ),
            ),
          ),
          if (favoured)
            IconButton(
              tooltip: 'Remove from favourites',
              onPressed: onRemove,
              icon: const Icon(Icons.favorite, size: 14),
              color: p.muted,
              style: IconButton.styleFrom(
                minimumSize: const Size(32, 32),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}
