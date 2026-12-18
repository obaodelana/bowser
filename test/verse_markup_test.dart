import 'package:bowser/models/verse_markup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses nesting and keeps unknown angle brackets literal', () {
    final runs = parseVerseMarkup(
      '<J>For God </J><ann>{Theos} <Mat 19:4></ann>'
      '<J> so <i>loved</i> the world</J><sup>e</sup><br/>'
      '<note>e Or <i>only begotten</i>; see <x>John 3:16</x></note>',
    );
    expect(
      runs.map((run) => run.text).join(),
      'For God {Theos} Mat 19:4 so loved the world'
      'e\n'
      'e Or only begotten; see John 3:16',
    );
    expect(runs.firstWhere((run) => run.text == 'For God ').marks, {
      VerseMark.jesus,
    });
    expect(runs.firstWhere((run) => run.text == '{Theos}').marks, {
      VerseMark.annotation,
      VerseMark.greekHebrew,
    });
    expect(
      runs.firstWhere((run) => run.text.trim() == 'Mat 19:4').marks,
      containsAll([VerseMark.annotation, VerseMark.crossref]),
    );
    expect(runs.firstWhere((run) => run.text == 'loved').marks, {
      VerseMark.jesus,
      VerseMark.italic,
    });
    expect(
      runs.firstWhere((run) => run.text == 'e' && run.marks.length == 1).marks,
      {VerseMark.superscript},
    );
    expect(runs.firstWhere((run) => run.text == '\n').marks, isEmpty);
    final noteRun = runs.firstWhere(
      (run) => run.text == 'Or ' || run.text == 'only begotten',
    );
    expect(noteRun.marks, contains(VerseMark.note));
    expect(
      runs.firstWhere((run) => run.text == 'John 3:16').marks,
      containsAll([VerseMark.note, VerseMark.crossref]),
    );
  });

  test('plain text drops markup, markers and notes but keeps annotations', () {
    final plain = plainVerseText(
      '<J>For God </J><ann>{Theos}</ann><J> so loved </J>'
      '<ann>(only begotten)</ann><sup>e</sup> the world.<br/>'
      '<note>e Or <i>only begotten</i>.</note>',
    );
    expect(plain, 'For God {Theos} so loved (only begotten) the world.');
  });

  test('plain text is unchanged for a translation without markup', () {
    const text = 'In the beginning God created the heavens and the earth.';
    expect(plainVerseText(text), text);
    expect(parseVerseMarkup(text), [VerseRun(text, const {})]);
  });

  test('paragraph starts are structural and strip cleanly', () {
    expect(verseStartsParagraph('<p/>Hello'), isTrue);
    expect(verseStartsParagraph('Hello'), isFalse);
    final runs = parseVerseMarkup('<p/>Hello<br/>world');
    expect(runs.map((run) => run.text).join(), 'Hello\nworld');
    expect(plainVerseText('<p/>Hello<br/>world'), 'Hello world');
  });

  test('splitting a verse moves attached notes out of the reading flow', () {
    final parts = splitVerseMarkup(
      '<J>For God so loved the world.</J><sup>e</sup><br/>'
      '<note>e Or <i>only begotten</i>.</note>',
    );
    expect(
      parts.body.map((run) => run.text).join(),
      'For God so loved the world.e',
    );
    expect(parts.body.last.marks, {VerseMark.superscript});
    expect(parts.notes.map((run) => run.text).join(), 'e Or only begotten.');
    expect(
      parts.notes.every((run) => run.marks.contains(VerseMark.note)),
      isTrue,
    );

    // The break before the note may have merged into the preceding plain run.
    final merged = splitVerseMarkup(
      'I shall not want.<br/><note>a See Revelation 7:17.</note>',
    );
    expect(merged.body.single.text, 'I shall not want.');
    expect(merged.notes.single.text, 'a See Revelation 7:17.');
  });

  test('annotations drop gloss braces and mark only real cross-references', () {
    final runs = parseVerseMarkup(
      '<J>For God </J><ann>{Theos}</ann><J> so loved </J>'
      '<ann>(only begotten)</ann> <ann><Rev 7:17></ann> '
      '<ann><75.4 lb / 34.2 kg></ann>',
    );
    expect(
      runs.map((run) => run.text).join(),
      'For God {Theos} so loved (only begotten) Rev 7:17 '
      '<75.4 lb / 34.2 kg>',
    );
    expect(
      runs.firstWhere((run) => run.text == '{Theos}').marks,
      containsAll([VerseMark.annotation, VerseMark.greekHebrew]),
    );
    expect(runs.firstWhere((run) => run.text == '(only begotten)').marks, {
      VerseMark.annotation,
    });
    expect(
      runs.firstWhere((run) => run.text == 'Rev 7:17').marks,
      containsAll([VerseMark.annotation, VerseMark.crossref]),
    );
    expect(
      runs
          .firstWhere((run) => run.text == '<75.4 lb / 34.2 kg>')
          .marks
          .contains(VerseMark.crossref),
      isFalse,
    );
    expect(isCrossReferenceAnnotation('<Rev 7:17>'), isTrue);
    expect(isCrossReferenceAnnotation('<3.77 t / 3.42 mt>'), isFalse);
  });

  test('rich translation tags render words, divine names and line markers', () {
    final runs = parseVerseMarkup(
      '<p/><q1>And <nd><w strong="H3068">LORD</w></nd> '
      '<w strong="H0430">God</w> <i>is</i> good</q1><br/>'
      '<blank/><br/><li2>Item</li2><br/><pi1>Indented</pi1>',
    );
    expect(
      runs.map((run) => run.text).join(),
      'And LORD God is good\n\nItem\nIndented',
    );
    expect(
      runs.firstWhere((run) => run.text == 'And ').marks,
      contains(VerseMark.poetry1),
    );
    expect(
      runs.firstWhere((run) => run.text == 'LORD').marks,
      contains(VerseMark.divineName),
    );
    expect(
      runs.firstWhere((run) => run.text.trim() == 'God').marks,
      contains(VerseMark.poetry1),
    );
    expect(
      runs.firstWhere((run) => run.text == 'Item').marks,
      contains(VerseMark.list2),
    );
    expect(
      plainVerseText(
        '<q1>And <nd><w strong="H3068">LORD</w></nd> '
        '<w strong="H0430">God</w> <i>is</i> good</q1>',
      ),
      'And LORD God is good',
    );
    expect(
      plainVerseText('A <w strong="H4210">Psalm</w> of David'),
      'A Psalm of David',
    );
  });

  test('heading, bold and unclosed unknown brackets are tolerated', () {
    final runs = parseVerseMarkup(
      '<h>The Bride</h> <b>bold</b> 1 < 2 and <unknown>',
    );
    expect(
      runs.map((run) => run.text).join(),
      'The Bride bold 1 < 2 and <unknown>',
    );
    expect(runs.firstWhere((run) => run.text == 'The Bride').marks, {
      VerseMark.inlineHeading,
    });
    expect(runs.firstWhere((run) => run.text == 'bold').marks, {
      VerseMark.bold,
    });
  });
}
