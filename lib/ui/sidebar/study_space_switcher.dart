import 'package:flutter/material.dart';

import '../../models/study_space.dart';
import '../widgets/icons/study_space_icon.dart';
import '../config/theme.dart';

class StudySpaceSwitcher extends StatelessWidget {
  const StudySpaceSwitcher({
    super.key,
    required this.compact,
    required this.spaces,
    required this.selectedIndex,
    required this.onSelected,
  });
  final bool compact;
  final List<StudySpace> spaces;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return PopupMenuButton<int>(
      tooltip: 'Switch study space',
      position: PopupMenuPosition.over,
      constraints: const BoxConstraints(minWidth: 250, maxWidth: 286),
      onSelected: onSelected,
      itemBuilder: (context) => [
        const PopupMenuItem<int>(
          enabled: false,
          height: 76,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Study spaces',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 7),
              Text(
                'Separate places for your reading.\nPreview only · not saved on reload',
                style: TextStyle(fontSize: 10, height: 1.6),
              ),
            ],
          ),
        ),
        for (var i = 0; i < spaces.length; i++)
          PopupMenuItem(
            value: i,
            height: 64,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        spaces[i].name,
                        style: const TextStyle(fontSize: 11),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        spaces[i].tabs.isEmpty
                            ? 'No tabs yet'
                            : '${spaces[i].tabs.length} open',
                        style: TextStyle(color: p.muted, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                if (selectedIndex == i) const Icon(Icons.check, size: 15),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        child: Row(
          children: [
            StudySpaceIcon(size: compact ? 16 : 18, color: p.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Study space',
                    style: TextStyle(fontSize: 9, color: p.muted),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    spaces[selectedIndex].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: compact ? 10 : 11),
                  ),
                ],
              ),
            ),
            if (!compact) Icon(Icons.unfold_more, size: 13, color: p.muted),
          ],
        ),
      ),
    );
  }
}
