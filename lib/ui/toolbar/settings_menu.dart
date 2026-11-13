import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../config/theme.dart';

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
    final p = ReadingPalette.of(context);
    final dark = widget.dark;
    return ShadPopover(
      controller: _popover,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: ShadDecoration(
        color: p.menu,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.line, width: 1),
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
              style: TextStyle(fontSize: 10, color: p.muted),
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
            color: ReadingPalette.of(context).muted,
          ),
          onPressed: _popover.toggle,
          backgroundColor: Colors.transparent,
          hoverBackgroundColor: p.active,
          foregroundColor: p.muted,
          hoverForegroundColor: p.muted,
        ),
      ),
    );
  }
}
