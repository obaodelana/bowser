import 'package:flutter/material.dart';

import '../../data/fixtures.dart';
import '../../domain/models/study_tab.dart';
import '../config/theme.dart';

class PassageTab extends StatelessWidget {
  const PassageTab({
    super.key,
    required this.tab,
    required this.selected,
    required this.compact,
    required this.onPressed,
  });
  final StudyTab tab;
  final bool selected;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final document = fixtureDocumentFor(tab);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: selected,
        child: Container(
          decoration: BoxDecoration(
            color: selected ? p.active : Colors.transparent,
            borderRadius: BorderRadius.circular(3),
            border: Border(
              left: BorderSide(
                color: selected ? ReadingPalette.edge : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 14 : 16,
                vertical: compact ? 16 : 18,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tab.title ?? document?.tabTitle ?? 'Search',
                  style: TextStyle(fontSize: compact ? 11 : 12),
                ),
                if (tab.isPinned && document != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    document.resource,
                    style: TextStyle(
                      fontSize: compact ? 9 : 10,
                      color: p.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
