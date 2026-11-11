import 'package:flutter/material.dart';

import '../config/theme.dart';

/// A sidebar tab row. The trailing affordance is a placeholder — closing and
/// tab menus are out of preview scope, so it never intercepts taps. It is
/// hidden until hover on desktop (touch has no hover, so compact keeps it
/// visible), and differs per pin state: close vs. more.
class PassageTab extends StatefulWidget {
  const PassageTab({
    super.key,
    required this.title,
    required this.selected,
    required this.pinned,
    required this.compact,
    required this.onPressed,
  });
  final String title;
  final bool selected;
  final bool pinned;
  final bool compact;
  final VoidCallback onPressed;

  @override
  State<PassageTab> createState() => _PassageTabState();
}

class _PassageTabState extends State<PassageTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final widget = this.widget;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: widget.selected,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Container(
            decoration: BoxDecoration(
              color: widget.selected ? p.active : Colors.transparent,
              borderRadius: BorderRadius.circular(3),
              border: Border(
                left: BorderSide(
                  color: widget.selected
                      ? ReadingPalette.edge
                      : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: TextButton(
              onPressed: widget.onPressed,
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 14 : 16,
                  vertical: widget.compact ? 16 : 18,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: widget.compact ? 11 : 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Opacity (not visibility) keeps the row layout stable
                  // while the affordance fades in on hover.
                  IgnorePointer(
                    child: Opacity(
                      opacity: widget.compact || _hovered ? 1 : 0,
                      child: Icon(
                        widget.pinned ? Icons.close : Icons.more_vert,
                        size: 13,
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
    );
  }
}
