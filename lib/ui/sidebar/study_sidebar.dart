import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/study_tab.dart';
import '../widgets/shortcut_hint.dart';
import '../config/theme.dart';
import '../../state/shell_state.dart';
import 'passage_tab.dart';
import 'study_space_switcher.dart';

/// Watches the session directly. [onAfterNavigate] lets a mobile panel close
/// itself after any selection; the desktop sidebar omits it.
class StudySidebar extends ConsumerWidget {
  const StudySidebar({
    super.key,
    required this.compact,
    this.showShortcutHints = true,
    this.onAfterNavigate,
  });
  final bool compact;
  final bool showShortcutHints;
  final VoidCallback? onAfterNavigate;

  void _openTab(WidgetRef ref, String? id) {
    ref.read(studySessionProvider.notifier).selectTab(id);
    onAfterNavigate?.call();
  }

  void _openSpace(WidgetRef ref, int index) {
    final spaceId = ref.read(studySessionProvider).spaces[index].id;
    ref.read(studySessionProvider.notifier).selectSpace(spaceId);
    onAfterNavigate?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final session = ref.watch(studySessionProvider);
    final space = session.space;
    final selectedIndex = session.spaces.indexWhere(
      (candidate) => candidate.id == session.activeSpaceId,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 16,
          24,
          compact ? 12 : 16,
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, compact ? 16 : 28, 12, 36),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'bowser'),
                    TextSpan(
                      text: '.',
                      style: TextStyle(color: p.muted),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontFamily: 'Reading',
                  fontSize: compact ? 24 : 28,
                  letterSpacing: -1.4,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _openTab(ref, null),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 18,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.add, size: 17, color: p.muted),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'New tab',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  if (!compact && showShortcutHints)
                    ShortcutHint('${shortcutModifier(context)} T'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TabGroup(
                      label: 'Pinned',
                      tabs: space.pinnedTabs.toList(),
                      selectedId: space.activeTabId,
                      pinned: true,
                      compact: compact,
                      onSelect: (id) => _openTab(ref, id),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 24,
                      ),
                      child: Divider(height: 1, color: p.line),
                    ),
                    _TabGroup(
                      label: 'Open tabs',
                      tabs: space.openTabs.toList(),
                      selectedId: space.activeTabId,
                      pinned: false,
                      compact: compact,
                      onSelect: (id) => _openTab(ref, id),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            StudySpaceSwitcher(
              compact: compact,
              spaces: session.spaces,
              selectedIndex: selectedIndex,
              onSelected: (index) => _openSpace(ref, index),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabGroup extends ConsumerWidget {
  const _TabGroup({
    required this.label,
    required this.tabs,
    required this.selectedId,
    required this.pinned,
    required this.compact,
    required this.onSelect,
  });
  final String label;
  final List<StudyTab> tabs;
  final String? selectedId;
  final bool pinned;
  final bool compact;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ReadingPalette.of(context);
    final summaries = ref.watch(tabSummariesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: p.muted,
                  fontSize: 10,
                  letterSpacing: .3,
                ),
              ),
              const Spacer(),
              if (pinned)
                Icon(Icons.push_pin_outlined, size: 11, color: p.muted),
            ],
          ),
        ),
        for (final tab in tabs)
          PassageTab(
            title: summaries[tab.id]?.title ?? tab.id,
            attribution: summaries[tab.id]?.attribution,
            selected: tab.id == selectedId,
            compact: compact,
            onPressed: () => onSelect(tab.id),
          ),
      ],
    );
  }
}
