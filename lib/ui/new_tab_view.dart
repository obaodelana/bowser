import 'package:flutter/material.dart';

import 'config/theme.dart';
import 'config/layout.dart';
import 'widgets/passage_search.dart';

/// The empty-tab page: the passage search with its results inline, where
/// the recent-searches list used to be — an empty query shows the recents.
class NewTabView extends StatelessWidget {
  const NewTabView({super.key, required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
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
                      autofocus: !compact,
                      emptyHint: 'Try John 1:1   or   “in the beginning”',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                      child: Text(
                        'Passage lookup reaches every book of the preview '
                        'catalog; chapters without shipped text open as a '
                        'placeholder.\nFull-text search is not connected.',
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.8,
                          color: p.muted,
                        ),
                      ),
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
