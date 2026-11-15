import 'package:flutter/material.dart' hide Tab;
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../../models/tab_page.dart';
import '../widgets/tab_title.dart';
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
    final p = ShadTheme.of(context).colorScheme;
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
                // The chapter only: the id already shows in the selector
                // beside it.
                page == null
                    ? 'New tab'
                    : chapterTitleOf(
                        page.title,
                        tab?.currentStudyTab.resourceId ?? '',
                      ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  color: page == null ? p.mutedForeground : p.foreground,
                ),
              ),
            ),
            if (page != null && !isCommentary) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: short ? 3 : 13),
                child: Text(
                  '/',
                  style: TextStyle(color: p.mutedForeground, fontSize: 11),
                ),
              ),
              TranslationSelector(short: short, compact: compact),
            ],
            if (page != null && isCommentary && !short) ...[
              Text(
                '   /   ',
                style: TextStyle(color: p.mutedForeground, fontSize: 11),
              ),
              Flexible(
                child: Text(
                  'Matthew Henry’s Commentary',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.mutedForeground, fontSize: 11),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
