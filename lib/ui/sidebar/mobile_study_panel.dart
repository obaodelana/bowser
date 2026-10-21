import 'package:flutter/material.dart';

import '../../domain/models/study_space.dart';
import '../theme.dart';
import 'study_sidebar.dart';

/// A full-screen drawer retains Flutter's modal focus and back/Escape handling.
class MobileStudyPanel extends StatelessWidget {
  const MobileStudyPanel({
    super.key,
    required this.width,
    required this.space,
    required this.spaces,
    required this.selectedId,
    required this.selectedSpaceIndex,
    required this.onSelect,
    required this.onSelectSpace,
    required this.onClose,
  });
  final double width;
  final StudySpace space;
  final List<StudySpace> spaces;
  final String? selectedId;
  final int selectedSpaceIndex;
  final ValueChanged<String?> onSelect;
  final ValueChanged<int> onSelectSpace;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Drawer(
    width: width,
    semanticLabel: 'Study panel',
    shape: const RoundedRectangleBorder(),
    backgroundColor: ReadingPalette.of(context).sidebar,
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
                IconButton(
                  tooltip: 'Close study panel',
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 20),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Expanded(
            child: StudySidebar(
              compact: false,
              showShortcutHints: false,
              space: space,
              spaces: spaces,
              selectedId: selectedId,
              selectedSpaceIndex: selectedSpaceIndex,
              onSelect: onSelect,
              onSelectSpace: onSelectSpace,
            ),
          ),
        ],
      ),
    ),
  );
}
