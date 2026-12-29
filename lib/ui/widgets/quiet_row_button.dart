// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// One quiet list row: a bold label over a muted detail line, on a ghost
/// [ShadButton] that fills its parent. The chrome's single row — search
/// results, recents, favourites, the panel's listings — so the button's
/// centered text style is pinned back to start in exactly one place.
class QuietRowButton extends StatelessWidget {
  const QuietRowButton({
    super.key,
    required this.title,
    required this.detail,
    required this.onPressed,
    this.compact = false,
    this.highlighted = false,
    this.onHover,
    this.padding,
    this.leading,
  });

  final String title;
  final String detail;
  final VoidCallback onPressed;

  /// The narrow new-tab/overlay paddings.
  final bool compact;

  /// Whether the row is the keyboard's current highlight (search results).
  final bool highlighted;

  /// Reports hover; the search results move the keyboard highlight with it.
  final ValueChanged<bool>? onHover;

  /// Overrides the standard row padding (the panel's denser listings).
  final EdgeInsetsGeometry? padding;

  /// Optional leading icon (e.g. [BookIcon]) shown beside the text column.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final subtle = ShadTheme.of(context).brightness == Brightness.dark
        ? Colors.white.withValues(alpha: .07)
        : Colors.black.withValues(alpha: .05);
    return ShadButton.ghost(
      onPressed: onPressed,
      onHoverChange: onHover,
      expands: true,
      height: 0,
      padding:
          padding ??
          EdgeInsets.symmetric(
            horizontal: compact ? 12 : 24,
            vertical: compact ? 8 : 12,
          ),
      backgroundColor: highlighted ? subtle : Colors.transparent,
      hoverBackgroundColor: subtle,
      foregroundColor: p.foreground,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            SizedBox(width: compact ? 10 : 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w500,
                    color: p.foreground,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    color: p.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
