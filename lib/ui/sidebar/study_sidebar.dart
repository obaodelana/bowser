import 'package:flutter/material.dart';

import '../../domain/models/study_space.dart';
import '../../domain/models/study_tab.dart';
import '../widgets/shortcut_hint.dart';
import '../theme.dart';
import 'passage_tab.dart';
import 'study_space_switcher.dart';

class StudySidebar extends StatelessWidget {
  const StudySidebar({
    super.key,
    required this.compact,
    required this.space,
    required this.spaces,
    required this.selectedId,
    required this.selectedSpaceIndex,
    required this.onSelect,
    required this.onSelectSpace,
    this.showShortcutHints = true,
  });
  final bool compact;
  final StudySpace space;
  final List<StudySpace> spaces;
  final String? selectedId;
  final int selectedSpaceIndex;
  final ValueChanged<String?> onSelect;
  final ValueChanged<int> onSelectSpace;
  final bool showShortcutHints;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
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
              onPressed: () => onSelect(null),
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
                      selectedId: selectedId,
                      pinned: true,
                      compact: compact,
                      onSelect: onSelect,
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
                      selectedId: selectedId,
                      pinned: false,
                      compact: compact,
                      onSelect: onSelect,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            StudySpaceSwitcher(
              compact: compact,
              spaces: spaces,
              selectedIndex: selectedSpaceIndex,
              onSelected: onSelectSpace,
            ),
          ],
        ),
      ),
    );
  }
}

class _TabGroup extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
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
            tab: tab,
            selected: tab.id == selectedId,
            compact: compact,
            onPressed: () => onSelect(tab.id),
          ),
      ],
    );
  }
}
