// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/book_divisions.dart';
import '../../models/tab.dart';
import '../config/theme.dart';
import '../widgets/icons/book_icon.dart';
import '../widgets/tab_title.dart';

/// Builds an evenly distributed multi-column grid using plain [Row]s so it
/// composes inside a [SingleChildScrollView] without nested scrollables.
Widget buildSelectorGridRows<T>({
  required List<T> items,
  required int columns,
  required double spacing,
  required double runSpacing,
  required Widget Function(T item) itemBuilder,
}) {
  final rows = <Widget>[];
  for (var start = 0; start < items.length; start += columns) {
    final rowChildren = <Widget>[];
    for (var col = 0; col < columns; col++) {
      if (col > 0) rowChildren.add(SizedBox(width: spacing));
      final index = start + col;
      if (index < items.length) {
        rowChildren.add(Expanded(child: itemBuilder(items[index])));
      } else {
        rowChildren.add(const Expanded(child: SizedBox.shrink()));
      }
    }
    if (rows.isNotEmpty) rows.add(SizedBox(height: runSpacing));
    rows.add(Row(children: rowChildren));
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
}

/// Interactive chapter or verse number cell with tabular numerals and quiet
/// hover/selected surface states.
class NumberTile extends StatefulWidget {
  const NumberTile({
    super.key,
    required this.number,
    required this.selected,
    required this.height,
    required this.fontSize,
    required this.borderRadius,
    required this.idleBackground,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final double height;
  final double fontSize;
  final double borderRadius;
  final Color idleBackground;
  final VoidCallback onTap;

  @override
  State<NumberTile> createState() => _NumberTileState();
}

class _NumberTileState extends State<NumberTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hoverBg = dark ? p.secondary : p.sidebar;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.selected
                ? p.foreground
                : (_hovered ? hoverBg : widget.idleBackground),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: widget.selected
                ? null
                : Border.all(
                    color: _hovered
                        ? p.foreground.withValues(alpha: 0.16)
                        : p.border,
                  ),
          ),
          child: Text(
            '${widget.number}',
            style: TextStyle(
              fontSize: widget.fontSize,
              fontWeight: widget.selected
                  ? FontWeight.w600
                  : (_hovered ? FontWeight.w500 : FontWeight.w400),
              color: widget.selected ? p.background : p.foreground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selected book or chapter hero pairing the sculpted [BookIcon] tile with a
/// Gelasio serif title and muted category/count subtitle.
class BookHeroHeader extends StatelessWidget {
  const BookHeroHeader({
    super.key,
    required this.bookId,
    required this.title,
    required this.subtitle,
    required this.tileBackground,
    this.titleSize = 32,
    this.tileSize = 44,
    this.iconSize = 24,
    this.expandTitle = true,
  });

  final String bookId;
  final String title;
  final String subtitle;
  final Color tileBackground;
  final double titleSize;
  final double tileSize;
  final double iconSize;
  final bool expandTitle;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final textCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Reading',
            fontSize: titleSize,
            height: 1.1,
            letterSpacing: -0.6,
            color: p.foreground,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: p.mutedForeground),
        ),
      ],
    );
    return Row(
      mainAxisSize: expandTitle ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Container(
          width: tileSize,
          height: tileSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tileBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: BookIcon(bookId: bookId, size: iconSize, selected: true),
        ),
        const SizedBox(width: 14),
        if (expandTitle) Expanded(child: textCol) else Flexible(child: textCol),
      ],
    );
  }
}

/// Quick-jump chip rendered in the "Top in `space`" footer on desktop.
class TopPassageChip extends StatefulWidget {
  const TopPassageChip({super.key, required this.anchor, required this.onTap});

  final StudyTab anchor;
  final VoidCallback onTap;

  @override
  State<TopPassageChip> createState() => _TopPassageChipState();
}

class _TopPassageChipState extends State<TopPassageChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hoverBg = dark ? p.secondary : p.sidebar;
    final label = chapterTitleOf(widget.anchor.title, widget.anchor.resourceId);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: _hovered ? hoverBg : p.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BookIcon(bookId: widget.anchor.location?.bookId, size: 13),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 12, color: p.foreground)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented Old Testament / New Testament switch for compact screens.
class TestamentSwitch extends StatelessWidget {
  const TestamentSwitch({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Testament selected;
  final ValueChanged<Testament> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    Widget tab(Testament value, String label) {
      final active = selected == value;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(value),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? p.background : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: active ? Border.all(color: p.border) : null,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                color: active ? p.foreground : p.mutedForeground,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          tab(Testament.oldTestament, 'Old Testament'),
          const SizedBox(width: 3),
          tab(Testament.newTestament, 'New Testament'),
        ],
      ),
    );
  }
}

/// Understated chevron back link (e.g. `< Books`, `< John chapters`).
class QuietBackLink extends StatelessWidget {
  const QuietBackLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chevron_left, size: 16, color: p.mutedForeground),
              const SizedBox(width: 2),
              Text(
                label,
                style: TextStyle(fontSize: 12.5, color: p.mutedForeground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Secondary bordered pill button (e.g. `Open chapter`).
class QuietOutlinedButton extends StatelessWidget {
  const QuietOutlinedButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: p.foreground.withValues(alpha: 0.16)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: p.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// Primary quiet ink action button (e.g. `Open John 3:16`).
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.height,
    required this.onTap,
    this.horizontalPadding = 16,
  });

  final String label;
  final double height;
  final VoidCallback onTap;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.foreground,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: p.background,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill toggle switching mobile chapter taps between instant open and
/// drilling into the verse grid.
class PickVerseToggle extends StatelessWidget {
  const PickVerseToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pick verse',
              style: TextStyle(fontSize: 12, color: p.foreground),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 28,
              height: 16,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: value ? p.foreground : p.canvas,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: value ? p.background : p.mutedForeground,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
