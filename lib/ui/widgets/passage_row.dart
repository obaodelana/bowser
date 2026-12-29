import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../config/layout.dart';
import 'icons/book_icon.dart';

/// Shared passage row used by both sidebar tabs ([PassageTab]) and the
/// new-tab page's "Continue reading" list: a square genre-tinted [BookIcon]
/// badge beside a single-line title and an optional muted subtitle (verse
/// excerpt in the sidebar; omitted in "Continue reading").
class PassageRow extends StatelessWidget {
  const PassageRow({
    super.key,
    required this.title,
    this.subtitle,
    this.bookId,
    this.kind = StudyTabKind.bible,
    this.selected = false,
    required this.compact,
    required this.onPressed,
    this.padding,
  });

  final String title;
  final String? subtitle;
  final String? bookId;
  final StudyTabKind kind;
  final bool selected;
  final bool compact;
  final VoidCallback onPressed;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: BookIcon.resolveColor(
          p,
          bookId: bookId,
          kind: kind,
          selected: selected,
        ).withValues(alpha: selected ? 0.11 : 0.07),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: p.border),
      ),
      child: Center(
        child: BookIcon(
          bookId: bookId,
          kind: kind,
          selected: selected,
          size: compact ? 17 : 18,
        ),
      ),
    );
    final titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.start,
      style: TextStyle(fontSize: compact ? 11 : 12, color: p.foreground),
    );
    final hasSubtitle = subtitle != null;
    final content = hasSubtitle
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(aspectRatio: 1, child: badge),
                const SizedBox(width: ReadingLayout.sidebarTabIconGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      titleText,
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontSize: compact ? 10 : 11,
                          fontWeight: FontWeight.w400,
                          color: p.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox.square(dimension: compact ? 28 : 30, child: badge),
              const SizedBox(width: ReadingLayout.sidebarTabIconGap),
              Expanded(child: titleText),
            ],
          );

    return ShadButton.ghost(
      onPressed: onPressed,
      expands: true,
      height: 0,
      padding:
          padding ??
          EdgeInsets.symmetric(
            horizontal: compact ? 14 : 16,
            vertical: compact ? 10 : 12,
          ),
      foregroundColor: p.foreground,
      hoverBackgroundColor: p.accent,
      child: content,
    );
  }
}
