import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/shell_state.dart';
import '../config/theme.dart';

/// The compact translation selector riding the reference address. Live: it
/// lists the installed translations, shows the active tab's translation
/// (the page's own — what the address bar names), and switching re-anchors
/// the tab through `StudySession.switchTranslation`, which also makes the
/// choice the target for new searches.
class TranslationSelector extends ConsumerWidget {
  const TranslationSelector({
    super.key,
    required this.short,
    required this.compact,
  });
  final bool short;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final installed = ref.watch(installedTranslationsProvider);
    final titles = [
      for (final id in installed)
        ref.watch(translationTitleForProvider(id)).value ?? id.toUpperCase(),
    ];
    // The address names the page's own translation: the active tab's
    // resource, or the target translation when no tab is open. Selected
    // from the session, not the identity-stable tab object — switching
    // mutates the tab in place.
    final activeTabResource = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab.resourceId,
      ),
    );
    final String current =
        activeTabResource ?? ref.watch(activeTranslationIdProvider);
    final currentTitle = ref.watch(translationTitleForProvider(current)).value;
    return PopupMenuButton<String>(
      tooltip: 'Bible translation',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      enabled: installed.length > 1,
      onSelected: (id) =>
          ref.read(studySessionProvider.notifier).switchTranslation(id),
      itemBuilder: (_) => [
        for (final (index, id) in installed.indexed)
          PopupMenuItem(
            value: id,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    titles.isEmpty ? id.toUpperCase() : titles[index],
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                if (id == current) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.check, size: 14, color: p.muted),
                ],
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              short
                  ? current.toUpperCase()
                  : currentTitle ?? current.toUpperCase(),
              style: TextStyle(fontSize: compact ? 9 : 11, color: p.muted),
            ),
            Icon(Icons.keyboard_arrow_down, size: 13, color: p.muted),
          ],
        ),
      ),
    );
  }
}
