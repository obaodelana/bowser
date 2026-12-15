import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/verse_markup.dart';
import '../config/theme.dart';

/// The styled spans for one verse's stored text, shared by the reading
/// page and the verse-across-translations panel. [base] carries the
/// surroundings' typography; the markup only overrides what its marks ask
/// for (colour, slant, weight, size).
List<InlineSpan> verseMarkupSpans({
  required String text,
  required TextStyle base,
  required ShadColorScheme scheme,
}) => verseMarkupRunSpans(
  runs: parseVerseMarkup(text),
  base: base,
  scheme: scheme,
);

/// The styled spans for an already-parsed list of [runs].
List<InlineSpan> verseMarkupRunSpans({
  required List<VerseRun> runs,
  required TextStyle base,
  required ShadColorScheme scheme,
}) {
  final baseSize = base.fontSize ?? 16;
  final spans = <InlineSpan>[];
  for (final run in runs) {
    var style = base;
    final marks = run.marks;
    if (marks.contains(VerseMark.jesus)) {
      style = style.copyWith(color: scheme.jesusWords);
    }
    if (marks.contains(VerseMark.annotation)) {
      style = style.copyWith(color: scheme.annotation);
    }
    if (marks.contains(VerseMark.crossref)) {
      style = style.copyWith(color: scheme.crossref);
    }
    if (marks.contains(VerseMark.note)) {
      style = style.copyWith(
        color:
            marks.contains(VerseMark.crossref) ||
                marks.contains(VerseMark.annotation) ||
                marks.contains(VerseMark.jesus)
            ? style.color
            : scheme.mutedForeground,
        fontSize: baseSize * .72,
        height: 1.65,
      );
    }
    if (marks.contains(VerseMark.bold)) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    }
    if (marks.contains(VerseMark.italic)) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    }
    if (marks.contains(VerseMark.inlineHeading)) {
      style = style.copyWith(
        fontStyle: FontStyle.italic,
        fontWeight: FontWeight.w600,
      );
    }
    if (marks.contains(VerseMark.superscript)) {
      style = style.copyWith(
        fontSize: baseSize * .62,
        height: 1,
        color: marks.contains(VerseMark.jesus)
            ? scheme.jesusWords
            : scheme.mutedForeground,
      );
    }
    spans.add(TextSpan(text: run.text, style: style));
  }
  return spans;
}
