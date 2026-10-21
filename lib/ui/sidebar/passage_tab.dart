import 'package:flutter/material.dart';

import '../config/theme.dart';

class PassageTab extends StatelessWidget {
  const PassageTab({
    super.key,
    required this.title,
    this.attribution,
    required this.selected,
    required this.compact,
    required this.onPressed,
  });
  final String title;
  final String? attribution;
  final bool selected;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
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
                Text(title, style: TextStyle(fontSize: compact ? 11 : 12)),
                if (attribution case final attribution?) ...[
                  const SizedBox(height: 7),
                  Text(
                    attribution,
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
