import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Shared height for all bordered controls in the browser bar
/// (translation dropdown, address pill, narrow reference chip, and
/// search field) so every control aligns to one crisp horizontal band
/// (issue #12 review).
const double barControlHeight = 38;

/// Shared bordered container for every bar control (translation dropdown,
/// address pill, narrow reference chip, and search field), guaranteeing
/// identical height, fill, border, and corner radius.
class BarControlContainer extends StatelessWidget {
  const BarControlContainer({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.focused = false,
    this.expand = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool focused;

  /// True for controls that fill their parent width (search field); false
  /// hugs the child horizontally so popovers do not stretch to screen width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Container(
      height: barControlHeight,
      alignment: expand ? Alignment.center : null,
      padding: padding,
      decoration: BoxDecoration(
        color: p.popover,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: focused ? p.ring : p.border),
      ),
      child: expand ? child : Center(widthFactor: 1, child: child),
    );
  }
}
