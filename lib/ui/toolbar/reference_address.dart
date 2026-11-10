import 'package:flutter/material.dart' hide Tab;

import '../../domain/models/tab.dart';
import '../../domain/models/tab_page.dart';
import '../config/theme.dart';
import 'translation_selector.dart';

class ReferenceAddress extends StatelessWidget {
  const ReferenceAddress({
    super.key,
    required this.tab,
    required this.page,
    required this.compact,
  });
  final Tab? tab;
  final TabPage? page;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final page = this.page;
    final isCommentary = tab?.currentStudyTab.kind == StudyTabKind.commentary;
    return LayoutBuilder(
      builder: (context, constraints) {
        final short = constraints.maxWidth < 340;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                page == null ? 'New tab' : page.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  color: page == null ? p.muted : p.ink,
                ),
              ),
            ),
            if (page != null && !isCommentary) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: short ? 3 : 13),
                child: Text(
                  '/',
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
              ),
              TranslationSelector(short: short, compact: compact),
            ],
            if (page != null && isCommentary && !short) ...[
              Text('   /   ', style: TextStyle(color: p.muted, fontSize: 11)),
              Flexible(
                child: Text(
                  'Matthew Henry’s Commentary',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
