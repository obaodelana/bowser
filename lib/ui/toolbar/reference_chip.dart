// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../widgets/icons/book_icon.dart';
import '../widgets/tab_title.dart';
import 'bar_control_container.dart';

/// Unified reference dropdown chip shared by the desktop [BrowserBar] and the
/// mobile [MobileBrowserBar]. Shows the active book icon and chapter label;
/// tapping toggles the full-screen [ReferenceSelector] and highlights the
/// chip with the focus ring while open.
class ReferenceChip extends ConsumerWidget {
  const ReferenceChip({super.key, this.maxWidth});

  /// Optional maximum width constraint (used on compact mobile bars so long
  /// book names ellipsize cleanly without crowding the search field).
  final double? maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final activeAnchor = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab,
      ),
    );
    final defaultRef = ref.watch(defaultReferenceProvider);
    final anchor = activeAnchor ?? defaultRef;
    final isBible =
        anchor.kind == StudyTabKind.bible && anchor.location != null;
    final isOpen = isBible && ref.watch(referenceSelectorOpenProvider);

    Widget wrapWidth(Widget child) {
      if (maxWidth == null) return child;
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth!),
        child: child,
      );
    }

    if (!isBible) {
      return wrapWidth(
        BarControlContainer(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            anchor.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.mutedForeground),
          ),
        ),
      );
    }

    final label = chapterTitleOf(anchor.title, anchor.resourceId);

    return wrapWidth(
      BarControlContainer(
        focused: isOpen,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('browser-reference-chip'),
            borderRadius: BorderRadius.circular(5),
            onTap: () =>
                ref.read(referenceSelectorOpenProvider.notifier).toggle(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: SizedBox(
                height: barControlHeight - 2,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BookIcon(
                      bookId: anchor.location?.bookId,
                      size: 14,
                      selected: isOpen,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isOpen
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: p.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isOpen
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 13,
                      color: isOpen ? p.ring : p.mutedForeground,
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
