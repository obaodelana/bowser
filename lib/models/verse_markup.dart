/// The inline markup carried in a verse's stored text.
///
/// Most translations are plain text. The Berean Annotated Bible stores
/// character formatting as a small tag vocabulary inside the verse body:
///
/// * `<J>…</J>` — the words of Jesus (red letter)
/// * `<nd>…</nd>` — a divine name (small-caps / emphasis)
/// * `<w strong="…">…</w>` — a Strong's-tagged word: the wrapper is
///   transparent to reading text; the number stays in the source for a
///   later feature and is not shown
/// * `<i>…</i>` — italics
/// * `<b>…</b>` — bold
/// * `<sup>…</sup>` — a footnote marker letter
/// * `<ann>…</ann>` — an inline annotation (names, Hebrew/Greek,
///   alternate manuscripts, literal renderings, cross-references). A
///   `{word}` annotation is a Hebrew/Greek gloss: the braces are dropped
///   from the reading text and the run is marked [VerseMark.greekHebrew].
///   An angle-bracket reference like `<Mat 19:4>` is marked
///   [VerseMark.crossref] so the reader can tap it.
/// * `<x>…</x>` — a cross-reference link inside a footnote
/// * `<h>…</h>` — an inline heading (e.g. a speaker label inside a verse)
/// * `<note>…</note>` — chapter footnotes attached to their verse
/// * `<p/>` — a new paragraph begins with this verse (verses without it
///   continue the paragraph the reading view is folding)
/// * `<br/>` — a line break within the current paragraph (poetry lines,
///   responses, and the break before attached footnotes)
/// * `<q1>…</q4>`, `<qr>`, `<li1>…<li4>`, `<lf>`, `<pc>`, `<pi1>…<pi3>`,
///   `<mi>` — paired line markers around poetry/list/indented lines
/// * `<blank/>` — a stanza/blank-line marker inside a verse
///
/// Only those exact tags are markup: literal angle-bracket references in
/// annotations such as `<Mat 19:4>` stay text. This library is pure Dart so
/// both the widget layer and the search feed share one reader.
library;

enum VerseMark {
  jesus,
  divineName,
  bold,
  italic,
  superscript,
  annotation,
  greekHebrew,
  crossref,
  inlineHeading,
  note,
  poetry1,
  poetry2,
  poetry3,
  poetry4,
  poetryRight,
  list1,
  list2,
  list3,
  list4,
  flushLeft,
  centeredLine,
  paragraphIndent1,
  paragraphIndent2,
  paragraphIndent3,
  marginIndent,
}

/// A run of text carrying the same set of [VerseMark]s. A `<br/>` arrives
/// as a run whose text is `'\n'`. The paragraph-start marker `<p/>` is
/// structural — callers group passages with [verseStartsParagraph] — so it
/// produces no run.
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

/// Whether [source] opens a new paragraph (its stored body begins with the
/// structural `<p/>` marker). Plain translations have no marker and keep
/// their one-passage-per-block layout.
bool verseStartsParagraph(String source) => source.startsWith('<p/>');

const Map<String, VerseMark> _openTags = {
  'J': VerseMark.jesus,
  'nd': VerseMark.divineName,
  'b': VerseMark.bold,
  'i': VerseMark.italic,
  'sup': VerseMark.superscript,
  'ann': VerseMark.annotation,
  'x': VerseMark.crossref,
  'h': VerseMark.inlineHeading,
  'note': VerseMark.note,
  'q1': VerseMark.poetry1,
  'q2': VerseMark.poetry2,
  'q3': VerseMark.poetry3,
  'q4': VerseMark.poetry4,
  'qr': VerseMark.poetryRight,
  'li1': VerseMark.list1,
  'li2': VerseMark.list2,
  'li3': VerseMark.list3,
  'li4': VerseMark.list4,
  'lf': VerseMark.flushLeft,
  'pc': VerseMark.centeredLine,
  'pi1': VerseMark.paragraphIndent1,
  'pi2': VerseMark.paragraphIndent2,
  'pi3': VerseMark.paragraphIndent3,
  'mi': VerseMark.marginIndent,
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
    if (inner == 'p' || inner == 'p/' || inner == 'p /') {
      flushPlain(open);
      cursor = close + 1;
      plainStart = cursor;
      continue;
    }
    if (inner == 'br' || inner == 'br/' || inner == 'br /') {
      flushPlain(open);
      emit('\n');
      cursor = close + 1;
      plainStart = cursor;
      continue;
    }
    if (inner == 'blank' || inner == 'blank/' || inner == 'blank /') {
      // The importer brackets a stanza gap with <br/> markers; the marker
      // itself carries no text.
      flushPlain(open);
      cursor = close + 1;
      plainStart = cursor;
      continue;
    }
    if (inner == 'w' || inner.startsWith('w ') || inner == '/w') {
      // Strong's wrapper: keep the display word, drop the tag and number.
      flushPlain(open);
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
  return _markAnnotations(runs);
}

final _bracedGloss = RegExp(r'\{([^{}]*)\}');
final _referenceAnnotation = RegExp(
  r'^\s*<(?:[1-3]\s?)?[A-Za-z][A-Za-z.]+\s+\d[^>]*>\s*$',
);

/// Whether [text] is an annotation holding a scripture reference such as
/// `<Mat 19:4>` (as opposed to a measurement like `<7 ft / 2.1 m>`).
bool isCrossReferenceAnnotation(String text) =>
    _referenceAnnotation.hasMatch(text);

/// Drops the wrapping angle brackets from a cross-reference annotation:
/// `<Mat 19:4>` reads `Mat 19:4` while keeping surrounding whitespace.
String referenceAnnotationText(String text) {
  final start = text.indexOf('<');
  final end = text.lastIndexOf('>');
  if (start == -1 || end <= start) return text;
  return text.replaceRange(
    start,
    end + 1,
    text.substring(start + 1, end).trim(),
  );
}

/// Annotation runs carry display markup: `{word}` glosses lose their
/// braces and become [VerseMark.greekHebrew]; angle references become
/// [VerseMark.crossref].
List<VerseRun> _markAnnotations(List<VerseRun> runs) {
  final output = <VerseRun>[];
  for (final run in runs) {
    if (!run.marks.contains(VerseMark.annotation) ||
        run.marks.contains(VerseMark.greekHebrew)) {
      output.add(run);
      continue;
    }
    final text = run.text;
    if (_bracedGloss.hasMatch(text)) {
      var cursor = 0;
      for (final match in _bracedGloss.allMatches(text)) {
        if (match.start > cursor) {
          output.add(VerseRun(text.substring(cursor, match.start), run.marks));
        }
        final braced = match.group(0)!;
        if (braced.isNotEmpty) {
          // Keep the braces in the reading text so the gloss reads as an
          // annotation; the dedicated mark gives it its own accent.
          output.add(VerseRun(braced, {...run.marks, VerseMark.greekHebrew}));
        }
        cursor = match.end;
      }
      if (cursor < text.length) {
        final tail = text.substring(cursor);
        output.add(
          isCrossReferenceAnnotation(tail)
              ? VerseRun(referenceAnnotationText(tail), {
                  ...run.marks,
                  VerseMark.crossref,
                })
              : VerseRun(tail, run.marks),
        );
      }
      continue;
    }
    output.add(
      isCrossReferenceAnnotation(text)
          ? VerseRun(referenceAnnotationText(text), {
              ...run.marks,
              VerseMark.crossref,
            })
          : run,
    );
  }
  return output;
}

/// A verse split into its flowing body and the attached footnotes that
/// follow it. The `<br/>` that introduced the first attached note is
/// dropped from the body so folded paragraphs read continuously, and the
/// callers place the note runs after the whole paragraph.
final class VerseMarkupParts {
  const VerseMarkupParts({required this.body, required this.notes});

  final List<VerseRun> body;
  final List<VerseRun> notes;
}

/// Splits [source] into reading text and attached footnotes.
VerseMarkupParts splitVerseMarkup(String source) {
  final runs = parseVerseMarkup(source);
  final noteIndex = runs.indexWhere(
    (run) => run.marks.contains(VerseMark.note),
  );
  if (noteIndex == -1) {
    return VerseMarkupParts(body: runs, notes: const []);
  }
  var body = runs.sublist(0, noteIndex);
  if (body.isNotEmpty && body.last.text.endsWith('\n')) {
    final last = body.last;
    final trimmed = last.text.substring(0, last.text.length - 1);
    body = [
      ...body.sublist(0, body.length - 1),
      if (trimmed.isNotEmpty) VerseRun(trimmed, last.marks),
    ];
  }
  return VerseMarkupParts(body: body, notes: runs.sublist(noteIndex));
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
