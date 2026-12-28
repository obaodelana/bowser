import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../widgets/shortcut_hint.dart';
import '../config/layout.dart';
import '../config/shortcut_manager.dart';
import '../config/theme.dart';
import '../../state/shell_state.dart';
import 'passage_tab.dart';
import 'study_space_switcher.dart';

/// Watches the session directly. [onAfterNavigate] lets a mobile panel close
/// itself after any selection; the desktop sidebar omits it.
class StudySidebar extends ConsumerWidget {
  const StudySidebar({super.key, required this.compact, this.onAfterNavigate});
  final bool compact;
  final VoidCallback? onAfterNavigate;

  void _openTab(WidgetRef ref, String? id) {
    ref.read(studySessionProvider.notifier).selectTab(id);
    onAfterNavigate?.call();
  }

  void _openSpace(WidgetRef ref, String spaceId) {
    ref.read(studySessionProvider.notifier).selectSpace(spaceId);
    onAfterNavigate?.call();
  }

  void _createSpace(WidgetRef ref, String name) {
    ref.read(studySessionProvider.notifier).createSpace(name);
    onAfterNavigate?.call();
  }

  void _renameSpace(WidgetRef ref, String spaceId, String name) {
    ref.read(studySessionProvider.notifier).renameSpace(spaceId, name);
  }

  void _deleteSpace(WidgetRef ref, String spaceId) {
    ref.read(studySessionProvider.notifier).deleteSpace(spaceId);
    onAfterNavigate?.call();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final session = ref.watch(studySessionProvider);
    final hasKeyboard = ref.watch(hardwareKeyboardConnectedProvider);
    final space = session.space;
    // Short landscape phones need the header and switcher to yield height
    // to the tab list (and avoid overflowing the sheet's SafeArea).
    final short = MediaQuery.sizeOf(context).height < 480;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(0, short ? 8 : 24, 0, short ? 8 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 22 : 24,
                short ? 6 : (compact ? 16 : 28),
                compact ? 18 : 20,
                short ? 12 : 36,
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'bowser'),
                    TextSpan(
                      text: '.',
                      style: TextStyle(color: p.mutedForeground),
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
            ShadButton.ghost(
              onPressed: () => _openTab(ref, null),
              expands: true,
              height: 0,
              padding: EdgeInsets.fromLTRB(
                ReadingLayout.sidebarRowInset(compact),
                short ? 10 : 18,
                compact ? 20 : 22,
                short ? 10 : 18,
              ),
              foregroundColor: p.foreground,
              hoverBackgroundColor: p.accent,
              child: Row(
                children: [
                  Icon(Icons.add, size: 17, color: p.mutedForeground),
                  const SizedBox(width: ReadingLayout.sidebarTabIconGap),
                  const Expanded(
                    child: Text(
                      'New tab',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  if (hasKeyboard)
                    ShortcutHint(AppShortcut.newTab.hintLabel(context)),
                ],
              ),
            ),
            Expanded(
              child: ReorderableListView.builder(
                primary: false,
                buildDefaultDragHandles: false,
                itemCount: space.tabs.length,
                onReorderItem: (oldIndex, newIndex) => ref
                    .read(studySessionProvider.notifier)
                    .reorderTab(oldIndex, newIndex),
                proxyDecorator: (child, index, animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (context, child) {
                      final t = Curves.easeInOut.transform(animation.value);
                      return Material(
                        color: Color.lerp(Colors.transparent, p.sidebar, t),
                        elevation: 4 * t,
                        shadowColor: p.foreground.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(3),
                        child: child,
                      );
                    },
                    child: child,
                  );
                },
                itemBuilder: (context, index) {
                  final tab = space.tabs[index];
                  final row = PassageTab(
                    title: tab.currentStudyTab.title,
                    excerpt: ref
                        .watch(tabExcerptProvider(tab.currentStudyTab))
                        .value,
                    bookId: tab.currentStudyTab.location?.bookId,
                    kind: tab.currentStudyTab.kind,
                    selected: tab.uuid == space.activeTabId,
                    compact: compact,
                    onPressed: () => _openTab(ref, tab.uuid),
                    onClose: () {
                      ref
                          .read(studySessionProvider.notifier)
                          .closeTab(tab.uuid);
                      onAfterNavigate?.call();
                    },
                  );
                  return switch (Theme.of(context).platform) {
                    TargetPlatform.linux ||
                    TargetPlatform.windows ||
                    TargetPlatform.macOS => ReorderableDragStartListener(
                      key: ValueKey(tab.uuid),
                      index: index,
                      child: row,
                    ),
                    TargetPlatform.iOS ||
                    TargetPlatform.android ||
                    TargetPlatform.fuchsia =>
                      ReorderableDelayedDragStartListener(
                        key: ValueKey(tab.uuid),
                        index: index,
                        child: row,
                      ),
                  };
                },
              ),
            ),
            // const SizedBox(height: 24),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
              child: StudySpaceSwitcher(
                compact: compact,
                spaces: session.spaces,
                selectedSpaceId: session.activeSpaceId,
                onSelected: (spaceId) => _openSpace(ref, spaceId),
                onCreate: (name) => _createSpace(ref, name),
                onRename: (spaceId, name) => _renameSpace(ref, spaceId, name),
                onDelete: (spaceId) => _deleteSpace(ref, spaceId),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
