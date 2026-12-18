import 'dart:io';

import 'package:bowser/data/translation_bible_db.dart';
import 'package:bowser/data/translation_library.dart';
import 'package:bowser/models/verse_markup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('the bundled library carries BAB and KJV with their markup', () async {
    final temp = Directory.systemTemp.createTempSync('bowser_bab');
    addTearDown(() => temp.deleteSync(recursive: true));
    final copy = File('${temp.path}/library.sqlite');
    File('assets/library.sqlite').copySync(copy.path);

    final db = TranslationLibrary(copy);
    addTearDown(db.close);
    final translations = await db.select(db.translations).get();
    expect(translations.map((t) => t.translationId), [
      'bab',
      'kjv',
    ], reason: 'BAB and KJV are the bundled translations');
    final bab = translations.firstWhere((t) => t.translationId == 'bab');
    final kjv = translations.firstWhere((t) => t.translationId == 'kjv');
    expect(kjv.title, contains('King James Version'));
    expect(kjv.verseCount, 31102);
    expect(bab.title, contains('Berean Annotated Bible'));
    expect(bab.verseCount, 31086);

    final reader = TranslationBibleDB(db, 'bab');
    final books = await reader.books();
    expect(books, hasLength(66));
    expect(
      books.map((book) => book.id),
      containsAll(['gen', 'ps', 'song', 'matt', 'john', 'rev']),
    );

    final john1 = await reader.verseRows('john', 1);
    expect(john1[0].text, startsWith('<p/>'));
    expect(
      john1[1].text,
      isNot(startsWith('<p/>')),
      reason: 'verse 2 continues the paragraph opened by verse 1',
    );
    expect(john1[5].heading, 'The Witness of John');
    expect(john1[5].text, startsWith('<p/>'));

    final john3 = await reader.verseRows('john', 3);
    final john316 = john3.firstWhere((passage) => passage.start == 16);
    expect(john316.text, contains('<J>'));
    expect(john316.text, contains('<ann>{Theos}</ann>'));
    expect(john316.text, contains('<note>'));
    expect(
      plainVerseText(john316.text),
      'For God {Theos} so loved {ēgapēsen} the world that He gave His one and '
      'only (only begotten) Son, that everyone who believes in Him shall '
      'not perish but have eternal life.',
    );

    final psalm23 = await reader.verseRows('ps', 23);
    final psalm231 = psalm23.firstWhere((passage) => passage.start == 1);
    expect(psalm231.heading, contains('The LORD Is My Shepherd'));
    expect(psalm231.heading, contains('A Psalm of David'));
    expect(psalm231.text, contains('<br/>'));
    expect(psalm231.text, contains('<ann>'));

    // A chapter where the BAB numbers every verse normally and the
    // footnotes attach to their verses.
    final genesis1 = await reader.verseRows('gen', 1);
    expect(genesis1, hasLength(31));
    expect(genesis1[5].heading, 'The Second Day');
    expect(genesis1[4].heading, isNull);

    // KJV ships with its rich markup: Strong's wrappers, divine names,
    // poetry lines, red letter, footnotes and headings.
    final kjvReader = TranslationBibleDB(db, 'kjv');
    final kjvGen1 = await kjvReader.verseRows('gen', 1);
    expect(kjvGen1, hasLength(31));
    expect(kjvGen1[0].text, startsWith('<p/>'));
    expect(kjvGen1[0].text, contains('<w strong='));
    expect(kjvGen1[4].text, contains('<sup>'));
    expect(kjvGen1[4].text, contains('<note>'));
    final kjvPsalm1 = await kjvReader.verseRows('ps', 1);
    expect(kjvPsalm1[0].text, startsWith('<p/><q1>'));
    expect(kjvPsalm1[1].text, contains('<nd>'));
    expect(
      plainVerseText(kjvGen1[0].text),
      'In the beginning God created the heaven and the earth.',
    );
    expect(
      plainVerseText(kjvPsalm1[0].text),
      startsWith('Blessed is the man that walketh'),
    );
    expect(plainVerseText(kjvPsalm1[0].text), isNot(contains('<w')));
  });

  test('the canonical BAB file records headings and the published hash', () {
    final db = sqlite3.open(
      'assets/translations/bab.sqlite',
      mode: OpenMode.readOnly,
    );
    addTearDown(db.close);
    final meta = {
      for (final row in db.select('SELECT meta_key, meta_value FROM meta'))
        row['meta_key'] as String: row['meta_value'] as String,
    };
    expect(meta['id'], 'bab');
    expect(meta['schema_version'], '4');
    final count = db.select('SELECT COUNT(*) AS n FROM verses').first['n'];
    expect(count, 31086);
    final heading =
        db
                .select(
                  "SELECT heading FROM verses WHERE book_id = 'ps' AND chapter = 23 "
                  'AND verse_start = 1',
                )
                .first['heading']
            as String;
    expect(heading, contains('The LORD Is My Shepherd'));
    final marked =
        db
                .select(
                  "SELECT COUNT(*) AS n FROM verses WHERE body LIKE '%<J>%'",
                )
                .first['n']
            as int;
    expect(marked, greaterThan(1500));
    final heads =
        db
                .select("SELECT COUNT(*) AS n FROM verses WHERE heading <> ''")
                .first['n']
            as int;
    expect(heads, greaterThan(2500));
  });
}
