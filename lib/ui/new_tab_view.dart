import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/tab.dart';
import '../state/shell_state.dart';
import 'config/theme.dart';
import 'config/layout.dart';
import 'widgets/passage_search.dart';

class NewTabView extends ConsumerWidget {
  const NewTabView({super.key, required this.compact});
  final bool compact;

  void _open(WidgetRef ref, StudyTab anchor) {
    ref.read(studySessionProvider.notifier).openTab(anchor);
    ref.read(searchHistoryProvider.notifier).record(anchor);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final history = ref.watch(searchHistoryProvider);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: ReadingLayout.pageGutter(compact),
                vertical: 48,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PassageSearch(
                      compact: compact,
                      newTab: true,
                      autofocus: !compact,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                      child: Text(
                        'Try John 1:1   or   “in the beginning”',
                        style: TextStyle(
                          fontSize: 10,
                          color: p.muted,
                          height: 1.7,
                        ),
                      ),
                    ),
                    if (history.entries.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(left: 24, bottom: 16),
                        child: Text(
                          'RECENT SEARCHES',
                          style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 1.3,
                            color: p.muted,
                          ),
                        ),
                      ),
                      for (final entry in history.entries.take(5))
                        _Entry(
                          title: entry.studyTab.title,
                          detail:
                              '${entry.hits} ${entry.hits == 1 ? 'search' : 'searches'}',
                          onPressed: () => _open(ref, entry.studyTab),
                        ),
                    ],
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

class _Entry extends StatelessWidget {
  const _Entry({
    required this.title,
    required this.detail,
    required this.onPressed,
  });
  final String title;
  final String detail;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 7),
                Text(detail, style: TextStyle(fontSize: 10, color: p.muted)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward, size: 14, color: p.muted),
        ],
      ),
    );
  }
}
