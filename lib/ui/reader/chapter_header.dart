// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab_page.dart';
import '../widgets/quiet_icon_button.dart';

class ChapterHeader extends StatelessWidget {
  const ChapterHeader({
    super.key,
    required this.page,
    required this.compact,
    this.isFavourite = false,
    this.onToggleFavourite,
  });
  final TabPage page;
  final bool compact;

  /// Whether the current chapter is already a favourite. The heart lives
  /// here, next to the typography control (issue #12 review), not in the
  /// address pill or the reading footer.
  final bool isFavourite;

  /// Toggles the current chapter's favourite; null greys the heart
  /// (commentary pages have no chapter to save).
  final VoidCallback? onToggleFavourite;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Tooltip(
              message: 'Reading typography · preview only',
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Text(
                  'Aa',
                  style: TextStyle(
                    fontFamily: 'Reading',
                    fontSize: 15,
                    color: p.mutedForeground,
                  ),
                ),
              ),
            ),
            QuietIconButton(
              label: isFavourite
                  ? 'Remove this chapter from favourites'
                  : 'Favourite this chapter',
              icon: Icon(
                isFavourite ? Icons.favorite : Icons.favorite_border,
                size: 16,
              ),
              onPressed: onToggleFavourite,
            ),
            if (!compact)
              const QuietIconButton(
                label: 'Reading options — preview only',
                icon: Icon(Icons.more_horiz, size: 16),
              ),
          ],
        ),
        const SizedBox(height: 48),
        if (page.subtitle case final subtitle?) ...[
          Text(
            subtitle.toUpperCase(),
            style: TextStyle(
              fontSize: compact ? 8 : 10,
              letterSpacing: 1.7,
              color: p.mutedForeground,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  page.title,
                  style: TextStyle(
                    fontFamily: 'Reading',
                    fontSize: compact ? 36 : 48,
                    height: 1.1,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
