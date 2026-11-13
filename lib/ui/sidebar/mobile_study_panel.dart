import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../config/theme.dart';
import '../widgets/quiet_icon_button.dart';
import 'study_sidebar.dart';

/// A full-screen drawer retains Flutter's modal focus and back/Escape handling.
class MobileStudyPanel extends StatelessWidget {
  const MobileStudyPanel({
    super.key,
    required this.width,
    required this.onClose,
  });
  final double width;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Drawer(
    width: width,
    semanticLabel: 'Study panel',
    shape: const RoundedRectangleBorder(),
    backgroundColor: ShadTheme.of(context).colorScheme.sidebar,
    child: SafeArea(
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: Row(
              children: [
                const SizedBox(width: 24),
                const Text('Study panel', style: TextStyle(fontSize: 13)),
                const Spacer(),
                QuietIconButton(
                  label: 'Close study panel',
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 20),
                  padding: const EdgeInsets.all(10),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Expanded(
            child: StudySidebar(
              compact: false,
              showShortcutHints: false,
              onAfterNavigate: onClose,
            ),
          ),
        ],
      ),
    ),
  );
}
