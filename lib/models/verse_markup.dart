/// The inline markup carried in a verse's stored text.
///
/// Most translations are plain text. The Berean Annotated Bible stores
/// character formatting as a small tag vocabulary inside the verse body:
///
/// * `<J>…</J>` — the words of Jesus (red letter)
/// * `<i>…</i>` — italics
/// * `<b>…</b>` — bold
/// * `<sup>…</sup>` — a footnote marker letter
/// * `<ann>…</ann>` — an inline annotation (names, Hebrew/Greek,
///   alternate manuscripts, literal renderings, cross-references)
/// * `<x>…</x>` — a cross-reference link inside a footnote
/// * `<h>…</h>` — an inline heading (e.g. a speaker label inside a verse)
/// * `<note>…</note>` — chapter footnotes attached to their verse
/// * `<br/>` — a paragraph / poetry-line break
///
/// Only those exact tags are markup: literal angle-bracket references in
/// annotations such as `<Mat 19:4>` stay text. This library is pure Dart so
/// both the widget layer and the search feed share one reader.
library;

enum VerseMark {
  jesus,
  bold,
  italic,
  superscript,
  annotation,
  crossref,
  inlineHeading,
  note,
}

/// A run of text carrying the same set of [VerseMark]s. A `<br/>` arrives
/// as a run whose text is `'\n'`.
final class VerseRun {
  const VerseRun(this.text, this.marks);

  final String text;
  final Set<VerseMark> marks;

  @override
  bool operator ==(Object other) =>
      other is VerseRun &&
      other.text == text &&
      other.marks.length == marks.length &&
      other.marks.containsAll(marks);

  @override
  int get hashCode => Object.hash(text, Object.hashAllUnordered(marks));

  @override
  String toString() => 'VerseRun(${text.replaceAll('\n', r'\n')}, $marks)';
}

const Map<String, VerseMark> _openTags = {
  'J': VerseMark.jesus,
  'b': VerseMark.bold,
  'i': VerseMark.italic,
  'sup': VerseMark.superscript,
  'ann': VerseMark.annotation,
  'x': VerseMark.crossref,
  'h': VerseMark.inlineHeading,
  'note': VerseMark.note,
};

/// Parses [source] into styled runs. Unknown `<...>` sequences are kept as
/// literal text; adjacent runs with identical marks are merged.
List<VerseRun> parseVerseMarkup(String source) {
  final runs = <VerseRun>[];
  final active = <VerseMark>{};

  void emit(String text) {
    if (text.isEmpty) return;
    final marks = Set<VerseMark>.unmodifiable(active);
    if (runs.isNotEmpty &&
        runs.last.marks.length == marks.length &&
        runs.last.marks.containsAll(marks)) {
      runs[runs.length - 1] = VerseRun(runs.last.text + text, marks);
    } else {
      runs.add(VerseRun(text, marks));
    }
  }

  var cursor = 0;
  var plainStart = 0;

  void flushPlain(int until) {
    if (until > plainStart) emit(source.substring(plainStart, until));
  }

  while (cursor < source.length) {
    final open = source.indexOf('<', cursor);
    if (open == -1) break;
    final close = source.indexOf('>', open + 1);
    if (close == -1) break;
    final inner = source.substring(open + 1, close);
    if (inner == 'br' || inner == 'br/' || inner == 'br /') {
      flushPlain(open);
      emit('\n');
      cursor = close + 1;
      plainStart = cursor;
      continue;
    }
    if (inner.startsWith('/')) {
      final mark = _openTags[inner.substring(1)];
      if (mark != null) {
        flushPlain(open);
        active.remove(mark);
        cursor = close + 1;
        plainStart = cursor;
        continue;
      }
    } else {
      final mark = _openTags[inner];
      if (mark != null) {
        flushPlain(open);
        active.add(mark);
        cursor = close + 1;
        plainStart = cursor;
        continue;
      }
    }
    // Unknown angle-bracket text (e.g. `<Mat 19:4>`) is literal: advance
    // past the `<` only so the rest stays ordinary text.
    cursor = open + 1;
  }
  flushPlain(source.length);
  return runs;
}

/// The plain reading text of [source]: markup removed, footnote markers
/// and attached notes left out, line breaks turned into spaces and runs of
/// whitespace collapsed. Used by the search feed and snippets so tags and
/// annotator notes never leak into indexed tokens or preview lines.
String plainVerseText(String source) {
  final buffer = StringBuffer();
  for (final run in parseVerseMarkup(source)) {
    if (run.marks.contains(VerseMark.note) ||
        run.marks.contains(VerseMark.superscript)) {
      continue;
    }
    buffer.write(run.text);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
