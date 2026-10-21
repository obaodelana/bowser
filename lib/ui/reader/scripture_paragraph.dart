import 'package:flutter/material.dart';

import '../config/theme.dart';

class ScriptureParagraph extends StatelessWidget {
  const ScriptureParagraph({
    super.key,
    required this.text,
    required this.compact,
    this.verse,
  });
  final String text;
  final bool compact;

  /// The verse label shown before the text: a bare verse number, or the
  /// `start–end` range for a passage whose text spans multiple verses.
  final String? verse;

  @override
  Widget build(BuildContext context) {
    final p = ReadingPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text.rich(
        TextSpan(
          style: TextStyle(
            fontFamily: 'Reading',
            fontSize: compact ? 16 : 19,
            height: 2,
            letterSpacing: .02,
            color: p.ink,
          ),
          children: [
            if (verse != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6, right: 7),
                  child: Text(
                    verse!,
                    style: TextStyle(
                      fontFamily: 'Chrome',
                      fontSize: 9,
                      height: 1,
                      color: p.muted,
                    ),
                  ),
                ),
              ),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}

class ReadingSectionHeading extends StatelessWidget {
  const ReadingSectionHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Reading',
          fontSize: 20,
          fontStyle: FontStyle.italic,
          height: 1.4,
          color: ReadingPalette.of(context).ink,
        ),
      ),
    ),
  );
}
