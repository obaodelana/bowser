import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';

/// The chapter part of a tab title, without its trailing translation id —
/// 'Proverbs 2 KJV' reads 'Proverbs 2'. Titles our anchors built always
/// carry the id; anything else (hand-written fixture anchors) passes
/// through untouched.
String _chapterLabel(StudyTab anchor) {
  final id = anchor.resourceId.toUpperCase();
  final title = anchor.title;
  return title.endsWith(' $id')
      ? title.substring(0, title.length - id.length - 1)
      : title;
}

/// The right panel bar: special cases beside the reading surface — never
/// ordinary navigation. It belongs to a tab: the host resolves the owning
/// tab's request and hands it in, so each tab carries its own panel. Today
/// it shows the favourites listing (the new-tab view's panel) and the
/// active tab's verse read across every installed translation, walked by
/// the chevron arrows at the panel's bottom; the closing is the toolbar's
/// panel toggle, not a control in here.
///
/// Dumb about layout: the host decides whether it is a desktop column or a
/// compact full-screen surface; the panel just fills the space it is given.
class RightPanel extends ConsumerWidget {
  const RightPanel({
    super.key,
    required this.request,
    required this.verseAnchor,
    required this.compact,
    this.onAfterNavigate,
  });

  /// What the owning tab asked the panel to show.
  final RightPanelRequest request;

  /// The verse the panel reads: the owning tab's current anchor, resolved
  /// by the host. Null under [VersePanel] means the tab has no chapter to
  /// read verses from — the panel says so honestly.
  final StudyTab? verseAnchor;

  final bool compact;

  /// Called after an in-panel navigation, so a compact host can dismiss
  /// its overlay; the desktop column ignores it.
  final VoidCallback? onAfterNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final (title, subtitle) = switch (request) {
      FavouritesPanel() => ('Favourites', 'Chapters you saved'),
      VersePanel() when verseAnchor != null => (
        // The chapter name without the tab title's translation id — each
        // verse row below already attributes its own translation.
        '${_chapterLabel(verseAnchor!)}:${verseAnchor!.location?.verse}',
        'In your installed translations',
      ),
      VersePanel() => ('Verses', 'Open a Bible chapter to read its verses'),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(left: BorderSide(color: p.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 20 : 24,
              compact ? 24 : 28,
              compact ? 20 : 24,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle.toUpperCase(),
                  style: TextStyle(
                    fontSize: compact ? 8 : 9,
                    letterSpacing: 1.7,
                    height: 1.6,
                    color: p.mutedForeground,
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
          Divider(height: 1, color: p.border),
          Expanded(
            child: switch (request) {
              FavouritesPanel() => _FavouritesList(
                compact: compact,
                onAfterNavigate: onAfterNavigate,
              ),
              VersePanel() when verseAnchor != null => _VerseList(
                anchor: verseAnchor!,
                compact: compact,
                onAfterNavigate: onAfterNavigate,
              ),
              VersePanel() => _PanelNote(
                compact: compact,
                text:
                    'Open a Bible chapter and its verses line up here '
                    'across your installed translations.',
              ),
            },
          ),
          if (request case VersePanel() when verseAnchor != null)
            _VerseNav(anchor: verseAnchor!, compact: compact),
        ],
      ),
    );
  }
}

/// A quiet panel line for a request the current tab cannot fill.
class _PanelNote extends StatelessWidget {
  const _PanelNote({required this.compact, required this.text});

  final bool compact;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.all(compact ? 20 : 24),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, height: 1.8, color: p.mutedForeground),
      ),
    );
  }
}

/// The verse panel's stepping row, pinned to the panel's very bottom: '<'
/// and '>' walk the owning tab's verse — through its own history — within
/// the chapter, greying at the bounds.
class _VerseNav extends ConsumerWidget {
  const _VerseNav({required this.anchor, required this.compact});

  final StudyTab anchor;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final location = anchor.location!;
    final count = ref
        .watch(
          verseCountProvider((
            anchor.resourceId,
            location.bookId,
            location.chapter,
          )),
        )
        .value;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 8 : 10,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous verse',
              onPressed: location.verse > 1
                  ? () => ref.read(studySessionProvider.notifier).stepVerse(-1)
                  : null,
              icon: Icon(
                Icons.chevron_left,
                size: 18,
                color: p.mutedForeground,
              ),
            ),
            IconButton(
              tooltip: 'Next verse',
              onPressed: count != null && count > 0 && location.verse < count
                  ? () => ref.read(studySessionProvider.notifier).stepVerse(1)
                  : null,
              icon: Icon(
                Icons.chevron_right,
                size: 18,
                color: p.mutedForeground,
              ),
            ),
            const Spacer(),
            Text(
              '${location.verse} of ${count ?? '…'}',
              style: TextStyle(fontSize: 9, color: p.mutedForeground),
            ),
          ],
        ),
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
    final p = ShadTheme.of(context).colorScheme;
    final favourites = ref.watch(favouritesProvider);
    if (favourites.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(compact ? 20 : 24),
        child: Text(
          'No favourites yet. The heart under a chapter saves it here.',
          style: TextStyle(fontSize: 10, height: 1.8, color: p.mutedForeground),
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
    final p = ShadTheme.of(context).colorScheme;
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
                          color: p.mutedForeground,
                        ),
                      ),
                    ),
                    Text(
                      verse.label,
                      style: TextStyle(
                        fontSize: compact ? 9 : 10,
                        fontFamily: 'Chrome',
                        color: p.mutedForeground,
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
                    color: verse.carried ? p.foreground : p.mutedForeground,
                  ),
                ),
              ],
            ),
          );
        },
      ),
      loading: () => Padding(
        padding: EdgeInsets.all(compact ? 20 : 24),
        child: Text(
          'Loading…',
          style: TextStyle(fontSize: 11, color: p.mutedForeground),
        ),
      ),
      error: (_, _) => Padding(
        padding: EdgeInsets.all(compact ? 20 : 24),
        child: Text(
          'This verse could not be read.',
          style: TextStyle(fontSize: 10, color: p.mutedForeground),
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
    final p = ShadTheme.of(context).colorScheme;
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
                  Text(
                    detail,
                    style: TextStyle(fontSize: 10, color: p.mutedForeground),
                  ),
                ],
              ),
            ),
          ),
          if (favoured)
            IconButton(
              tooltip: 'Remove from favourites',
              onPressed: onRemove,
              icon: const Icon(Icons.favorite, size: 14),
              color: p.mutedForeground,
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
