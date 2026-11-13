import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SettingsMenu extends StatefulWidget {
  const SettingsMenu({
    super.key,
    required this.dark,
    required this.onToggleTheme,
  });
  final bool dark;
  final VoidCallback onToggleTheme;

  @override
  State<SettingsMenu> createState() => _SettingsMenuState();
}

class _SettingsMenuState extends State<SettingsMenu> {
  final _popover = ShadPopoverController();

  @override
  void dispose() {
    _popover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final dark = widget.dark;
    return ShadPopover(
      controller: _popover,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: ShadDecoration(
        color: p.popover,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.border, width: 1),
          radius: BorderRadius.circular(12),
        ),
      ),
      popover: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShadButton.ghost(
            onPressed: () {
              widget.onToggleTheme();
              _popover.hide();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 16,
                ),
                const SizedBox(width: 12),
                Text(
                  dark ? 'Switch to light theme' : 'Switch to dark theme',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              'Visual preview · KJV excerpts',
              style: TextStyle(fontSize: 10, color: p.mutedForeground),
            ),
          ),
        ],
      ),
      child: Tooltip(
        message: 'Settings',
        waitDuration: const Duration(milliseconds: 500),
        child: ShadIconButton(
          icon: Icon(
            Icons.settings_outlined,
            size: 17,
            color: ShadTheme.of(context).colorScheme.mutedForeground,
          ),
          onPressed: _popover.toggle,
          backgroundColor: Colors.transparent,
          hoverBackgroundColor: p.accent,
          foregroundColor: p.mutedForeground,
          hoverForegroundColor: p.mutedForeground,
        ),
      ),
    );
  }
}
