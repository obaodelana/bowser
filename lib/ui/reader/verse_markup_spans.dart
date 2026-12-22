import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/verse_markup.dart';
import '../config/theme.dart';

/// Owns the [TapGestureRecognizer]s created for clickable cross-references
/// in one rendered text, so a rebuild can replace and dispose them without
/// leaking recognizers. Call [reset] before building new spans.
final class VerseMarkupLinkSet {
  final _recognizers = <TapGestureRecognizer>[];

  void _add(TapGestureRecognizer recognizer) => _recognizers.add(recognizer);

  void reset() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  void dispose() => reset();
}

/// The styled spans for one verse's stored text, shared by the reading
/// page and the verse-across-translations panel. [base] carries the
/// surroundings' typography; the markup only overrides what its marks ask
/// for (colour, slant, weight, size).
List<InlineSpan> verseMarkupSpans({
  required String text,
  required TextStyle base,
  required ShadColorScheme scheme,
  ValueChanged<String>? onReferenceTap,
  VerseMarkupLinkSet? links,
}) => verseMarkupRunSpans(
  runs: parseVerseMarkup(text),
  base: base,
  scheme: scheme,
  onReferenceTap: onReferenceTap,
  links: links,
);

/// The styled spans for an already-parsed list of [runs].
/// The leading indentation level asked for by line-marker marks on a run.
int lineIndentOf(Set<VerseMark> marks) {
  if (marks.contains(VerseMark.poetry1)) return 1;
  if (marks.contains(VerseMark.poetry2)) return 2;
  if (marks.contains(VerseMark.poetry3)) return 3;
  if (marks.contains(VerseMark.poetry4)) return 4;
  if (marks.contains(VerseMark.list1)) return 1;
  if (marks.contains(VerseMark.list2)) return 2;
  if (marks.contains(VerseMark.list3)) return 3;
  if (marks.contains(VerseMark.list4)) return 4;
  if (marks.contains(VerseMark.paragraphIndent1)) return 1;
  if (marks.contains(VerseMark.paragraphIndent2)) return 2;
  if (marks.contains(VerseMark.paragraphIndent3)) return 3;
  if (marks.contains(VerseMark.marginIndent)) return 1;
  return 0;
}

List<InlineSpan> verseMarkupRunSpans({
  required List<VerseRun> runs,
  required TextStyle base,
  required ShadColorScheme scheme,
  ValueChanged<String>? onReferenceTap,
  VerseMarkupLinkSet? links,
  bool startOfLine = true,
}) {
  final baseSize = base.fontSize ?? 16;
  final spans = <InlineSpan>[];
  var atLineStart = startOfLine;
  for (final run in runs) {
    var style = base;
    final marks = run.marks;
    var text = run.text;
    final isNote = marks.contains(VerseMark.note);
    final isAnnotation = marks.contains(VerseMark.annotation);
    final isGreekHebrew = marks.contains(VerseMark.greekHebrew);
    final isCrossref = marks.contains(VerseMark.crossref);
    final isJesus = marks.contains(VerseMark.jesus);
    if (marks.contains(VerseMark.divineName)) {
      style = style.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: .3,
        fontFeatures: const [FontFeature.enable('smcp')],
      );
    }
    if (isJesus) {
      style = style.copyWith(color: scheme.jesusWords);
    }
    if (isAnnotation) {
      // Annotations sit quietly beside the text: small and muted like
      // footnotes, still readable as an insight.
      style = style.copyWith(
        color: scheme.mutedForeground,
        fontSize: baseSize * .82,
      );
    }
    if (isGreekHebrew) {
      // Hebrew/Greek glosses keep their braces, a distinct accent and the
      // reading size; they never shrink.
      style = style.copyWith(color: scheme.annotation, fontSize: baseSize);
    }
    if (isCrossref) {
      style = style.copyWith(color: scheme.crossref);
    }
    if (isNote) {
      style = style.copyWith(
        color: isCrossref || isGreekHebrew || isJesus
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
        color: isJesus ? scheme.jesusWords : scheme.mutedForeground,
      );
    }
    if (!isNote && atLineStart) {
      final indent = lineIndentOf(marks);
      if (indent > 0) text = '${'\u2003' * indent}$text';
    }
    if (isCrossref && onReferenceTap != null) {
      final recognizer = TapGestureRecognizer()
        ..onTap = () => onReferenceTap(run.text);
      links?._add(recognizer);
      spans.add(
        TextSpan(
          text: text,
          style: style,
          recognizer: recognizer,
          mouseCursor: SystemMouseCursors.click,
        ),
      );
    } else {
      spans.add(TextSpan(text: text, style: style));
    }
    if (text.isNotEmpty) {
      atLineStart = text.endsWith('\n');
    }
  }
  return spans;
}
