import 'package:flutter/material.dart';

import '../../data/fixtures.dart';
import '../config/theme.dart';
import 'translation_selector.dart';

class ReferenceAddress extends StatelessWidget {
  const ReferenceAddress({
    super.key,
    required this.document,
    required this.compact,
  });
  final ReadingDocument? document;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    final doc = document;
    return LayoutBuilder(
      builder: (context, constraints) {
        final short = constraints.maxWidth < 340;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                doc == null
                    ? 'New tab'
                    : doc.commentary
                    ? 'John 1'
                    : doc.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  color: doc == null ? p.muted : p.ink,
                ),
              ),
            ),
            if (doc != null && !doc.commentary) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: short ? 3 : 13),
                child: Text(
                  '/',
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
              ),
              TranslationSelector(short: short, compact: compact),
            ],
            if (doc != null && doc.commentary && !short) ...[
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
