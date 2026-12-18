import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/passage.dart';
import '../../models/verse_markup.dart';
import 'verse_markup_spans.dart';

/// A run of passages that read as one paragraph. Consecutive verses stay
/// inline — only `<br/>` breaks a line inside the paragraph — while the
/// next paragraph begins a new block with breathing room above it.
final class ScriptureBlock {
  const ScriptureBlock({this.heading, required this.passages});

  final String? heading;
  final List<Passage> passages;

  int get start => passages.first.start;
  int get end => passages.last.end;
}

/// Fold [passages] into paragraphs. A page carrying `<p/>` markers (the BAB)
/// groups each verse without a marker into the paragraph before it; a plain
/// translation has no markers and keeps its one-block-per-passage rhythm.
List<ScriptureBlock> groupScripturePassages(List<Passage> passages) {
  final explicitParagraphs = passages.any(
    (passage) => verseStartsParagraph(passage.text),
  );
  final blocks = <ScriptureBlock>[];
  var current = <Passage>[];
  String? heading;

  void flush() {
    if (current.isNotEmpty) {
      blocks.add(
        ScriptureBlock(
          heading: heading,
          passages: List<Passage>.unmodifiable(current),
        ),
      );
    }
    current = <Passage>[];
    heading = null;
  }

  for (final passage in passages) {
    final starts =
        current.isEmpty ||
        !explicitParagraphs ||
        passage.heading != null ||
        verseStartsParagraph(passage.text);
    if (starts) {
      flush();
      heading = passage.heading;
    }
    current.add(passage);
  }
  flush();
  return blocks;
}

class ScriptureParagraph extends StatefulWidget {
  const ScriptureParagraph({
    super.key,
    required this.passages,
    required this.compact,
    this.onReferenceTap,
  });
  final List<Passage> passages;
  final bool compact;

  /// Called with the reference text when a cross-reference annotation or
  /// footnote link is tapped.
  final ValueChanged<String>? onReferenceTap;

  @override
  State<ScriptureParagraph> createState() => _ScriptureParagraphState();
}

class _ScriptureParagraphState extends State<ScriptureParagraph> {
  final _links = VerseMarkupLinkSet();

  @override
  void dispose() {
    _links.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final compact = widget.compact;
    final base = TextStyle(
      fontFamily: 'Reading',
      fontSize: compact ? 16 : 19,
      height: 2,
      letterSpacing: .02,
      color: p.foreground,
    );
    _links.reset();
    final children = <InlineSpan>[];
    final notes = <List<VerseRun>>[];
    var atLineStart = true;
    for (final (index, passage) in widget.passages.indexed) {
      final parts = splitVerseMarkup(passage.text);
      if (parts.notes.isNotEmpty) notes.add(parts.notes);
      // A line marker opening the verse indents its verse number too, so
      // poetry reads "    1 Blessed…" rather than hanging the number left.
      final leadingIndent = atLineStart && parts.body.isNotEmpty
          ? lineIndentOf(parts.body.first.marks)
          : 0;
      final verseNumberIndent = leadingIndent * base.fontSize!;
      children
        ..add(
          WidgetSpan(
            alignment: PlaceholderAlignment.top,
            child: Padding(
              padding: EdgeInsets.only(
                top: 6,
                left: (index == 0 ? 0 : 5) + verseNumberIndent,
                right: 7,
              ),
              child: Text(
                passage.start == passage.end
                    ? '${passage.start}'
                    : '${passage.start}–${passage.end}',
                style: TextStyle(
                  fontFamily: 'Chrome',
                  fontSize: 9,
                  height: 1,
                  color: p.mutedForeground,
                ),
              ),
            ),
          ),
        )
        ..addAll(
          verseMarkupRunSpans(
            runs: parts.body,
            base: base,
            scheme: p,
            onReferenceTap: widget.onReferenceTap,
            links: _links,
            startOfLine: leadingIndent > 0 ? false : atLineStart,
          ),
        );
      atLineStart =
          parts.body.isNotEmpty && parts.body.last.text.endsWith('\n');
    }
    if (notes.isNotEmpty) {
      children.add(TextSpan(text: '\n', style: base));
      for (final (index, note) in notes.indexed) {
        if (index > 0) children.add(TextSpan(text: '\n', style: base));
        children.addAll(
          verseMarkupRunSpans(
            runs: note,
            base: base,
            scheme: p,
            onReferenceTap: widget.onReferenceTap,
            links: _links,
          ),
        );
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text.rich(TextSpan(style: base, children: children)),
    );
  }
}

class ReadingSectionHeading extends StatelessWidget {
  const ReadingSectionHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final style = TextStyle(
      fontFamily: 'Reading',
      fontSize: 20,
      fontStyle: FontStyle.italic,
      height: 1.4,
      color: p.foreground,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            style: style,
            children: verseMarkupSpans(text: text, base: style, scheme: p),
          ),
        ),
      ),
    );
  }
}
