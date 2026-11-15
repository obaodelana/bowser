import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../config/layout.dart';
import '../config/theme.dart';
import '../widgets/icons/book_icon.dart';
import '../widgets/quiet_icon_button.dart';

/// A sidebar tab row. The trailing × closes the tab ([onClose]) — it is
/// hidden until hover on desktop (touch has no hover, so compact keeps it
/// visible) and always tappable when visible.
class PassageTab extends StatefulWidget {
  const PassageTab({
    super.key,
    required this.title,
    this.excerpt,
    this.bookId,
    this.kind = StudyTabKind.bible,
    required this.selected,
    required this.compact,
    required this.onPressed,
    required this.onClose,
  });
  final String title;
  final String? excerpt;
  final String? bookId;
  final StudyTabKind kind;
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
      padding: const EdgeInsets.only(top: 2),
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
            child: Stack(
              alignment: Alignment.centerRight,
              children: [
                ShadButton.ghost(
                  onPressed: widget.onPressed,
                  expands: true,
                  height: 0,
                  padding: EdgeInsets.fromLTRB(
                    ReadingLayout.sidebarRowInset(widget.compact),
                    widget.compact ? 10 : 12,
                    (!widget.compact && !_hovered) ? 8 : 40,
                    widget.compact ? 10 : 12,
                  ),
                  foregroundColor: p.foreground,
                  hoverBackgroundColor: p.accent,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color:
                                  BookIcon.resolveColor(
                                    p,
                                    bookId: widget.bookId,
                                    kind: widget.kind,
                                    selected: widget.selected,
                                  ).withValues(
                                    alpha: widget.selected ? 0.11 : 0.07,
                                  ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: p.border),
                            ),
                            child: Center(
                              child: BookIcon(
                                bookId: widget.bookId,
                                kind: widget.kind,
                                selected: widget.selected,
                                size: widget.compact ? 17 : 18,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: ReadingLayout.sidebarTabIconGap),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  fontSize: widget.compact ? 11 : 12,
                                  color: p.foreground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.excerpt ?? '…',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  fontSize: widget.compact ? 10 : 11,
                                  fontWeight: FontWeight.w400,
                                  color: p.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Overlay on desktop so the excerpt uses the full width when
                // unhovered; compact reserves right padding since × stays visible.
                Positioned(
                  right: 8,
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
