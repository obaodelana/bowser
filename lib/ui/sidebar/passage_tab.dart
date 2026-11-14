import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../config/theme.dart';
import '../widgets/quiet_icon_button.dart';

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
                  child: ShadButton.ghost(
                    onPressed: widget.onPressed,
                    expands: true,
                    height: 0,
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.compact ? 14 : 16,
                      vertical: widget.compact ? 16 : 18,
                    ),
                    foregroundColor: p.foreground,
                    hoverBackgroundColor: p.accent,
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      style: TextStyle(fontSize: widget.compact ? 11 : 12),
                    ),
                  ),
                ),
                // Opacity (not visibility) keeps the row layout stable
                // while the × fades in on hover. Unlike the title, the ×
                // must not sit inside the title button: it is its own tap
                // target.
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Opacity(
                    opacity: widget.compact || _hovered ? 1 : 0,
                    child: QuietIconButton(
                      label: 'Close tab',
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close, size: 14),
                      size: 28,
                      padding: const EdgeInsets.all(6),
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
