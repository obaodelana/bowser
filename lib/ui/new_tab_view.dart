import 'package:flutter/material.dart';

import '../state/shell_state.dart';
import 'config/theme.dart';
import 'config/layout.dart';
import 'widgets/preview_search.dart';

class NewTabView extends StatelessWidget {
  const NewTabView({
    super.key,
    required this.destinations,
    required this.onSelect,
    required this.compact,
  });
  final List<TabDestination> destinations;
  final ValueChanged<TabDestination> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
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
                    PreviewSearch(
                      compact: compact,
                      newTab: true,
                      onPressed: () => _previewNotice(context),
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
                    Padding(
                      padding: const EdgeInsets.only(left: 24, bottom: 16),
                      child: Text(
                        'REFERENCE',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 1.3,
                          color: p.muted,
                        ),
                      ),
                    ),
                    for (final destination in destinations)
                      _ReferenceEntry(
                        destination: destination,
                        onPressed: () => onSelect(destination),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                      child: Text(
                        'Search preview · choose a sample passage above.\nFull-text search is not connected.',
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

  void _previewNotice(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Search preview', style: TextStyle(fontSize: 18)),
      content: const Text(
        'Choose one of the sample passages to preview the reading layout. Passage lookup and full-text search are not connected.',
        style: TextStyle(fontSize: 13, height: 1.6),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}

class _ReferenceEntry extends StatelessWidget {
  const _ReferenceEntry({required this.destination, required this.onPressed});
  final TabDestination destination;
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
                Text(
                  destination.page.title,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 7),
                Text(
                  destination.resourceName,
                  style: TextStyle(fontSize: 10, color: p.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward, size: 14, color: p.muted),
        ],
      ),
    );
  }
}
