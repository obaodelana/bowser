import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../config/theme.dart';

/// A sidebar tab row. The trailing × closes the tab ([onClose]) — it is
/// hidden until hover on desktop (touch has no hover, so compact keeps it
/// visible) and always tappable when visible.
class PassageTab extends StatefulWidget {
  const PassageTab({
    super.key,
    required this.title,
    required this.selected,
    required this.compact,
    required this.onPressed,
    required this.onClose,
  });
  final String title;
  final bool selected;
  final bool compact;
  final VoidCallback onPressed;
  final VoidCallback onClose;

  @override
  State<PassageTab> createState() => _PassageTabState();
}

class _PassageTabState extends State<PassageTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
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
              color: widget.selected ? p.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(3),
              border: Border(
                left: BorderSide(
                  color: widget.selected ? p.edge : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: widget.onPressed,
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.compact ? 14 : 16,
                        vertical: widget.compact ? 16 : 18,
                      ),
                    ),
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: widget.compact ? 11 : 12),
                    ),
                  ),
                ),
                // Opacity (not visibility) keeps the row layout stable
                // while the × fades in on hover. Unlike the title, the ×
                // must not sit inside the TextButton: it is its own tap
                // target.
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Opacity(
                    opacity: widget.compact || _hovered ? 1 : 0,
                    child: IconButton(
                      tooltip: 'Close tab',
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close, size: 14),
                      color: p.mutedForeground,
                      constraints: const BoxConstraints(minWidth: 28),
                      padding: const EdgeInsets.all(6),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
