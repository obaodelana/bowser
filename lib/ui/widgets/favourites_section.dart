import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../../state/shell_state.dart';
import 'icons/book_icon.dart';

/// The new-tab page's favourites section (issue #27, Option B): a quiet
/// 2-column grid of monochrome bookmark pills, with 'View all' handing the
/// full listing to the right panel. Hidden when no favourites are saved.
class FavouritesSection extends ConsumerWidget {
  const FavouritesSection({super.key, required this.compact});

  final bool compact;

  /// How many favourites preview here before 'View all' takes over.
  static const previewRows = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final favourites = ref.watch(favouritesProvider);
    if (favourites.isEmpty) return const SizedBox.shrink();
    final visible = favourites.take(previewRows).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Favourites',
                  style: TextStyle(
                    fontFamily: 'Chrome',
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
        for (var i = 0; i < visible.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _FavouritePill(favourite: visible[i], compact: compact),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: i + 1 < visible.length
                    ? _FavouritePill(
                        favourite: visible[i + 1],
                        compact: compact,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FavouritePill extends ConsumerWidget {
  const _FavouritePill({required this.favourite, required this.compact});

  final StudyTab favourite;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.popover,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ShadButton.ghost(
          onPressed: () {
            ref.read(studySessionProvider.notifier).openTab(favourite);
          },
          expands: true,
          height: 0,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 14,
            vertical: compact ? 10 : 11,
          ),
          foregroundColor: p.foreground,
          hoverForegroundColor: p.foreground,
          hoverBackgroundColor: p.accent,
          decoration: const ShadDecoration(
            border: ShadBorder.none,
            focusedBorder: ShadBorder.none,
            secondaryBorder: ShadBorder.none,
            secondaryFocusedBorder: ShadBorder.none,
          ),
          child: Row(
            children: [
              BookIcon(
                bookId: favourite.location?.bookId,
                kind: favourite.kind,
                size: compact ? 15 : 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  favourite.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                favourite.resourceId.toUpperCase(),
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: compact ? 9 : 10,
                  color: p.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
