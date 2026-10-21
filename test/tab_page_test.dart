import 'package:bowser/domain/models/passage.dart';
import 'package:bowser/domain/models/tab_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const single = Passage(
    verseStart: 3,
    verseEnd: 3,
    text:
        'All things were made by him; and without him was not any thing made.',
  );
  const range = Passage(
    verseStart: 4,
    verseEnd: 5,
    text: 'In him was life; and the life was the light of men.',
    heading: 'The light of men',
  );

  test('a passage covers an inclusive verse range', () {
    expect(single.verseStart, 3);
    expect(single.verseEnd, 3, reason: 'a single verse spans itself');
    expect(range.verseStart, 4);
    expect(range.verseEnd, 5);
    expect(single.heading, isNull);
    expect(range.heading, 'The light of men');
  });

  test('passage ranges are validated', () {
    expect(
      () => Passage(verseStart: 0, verseEnd: 1, text: 'x'),
      throwsA(isA<AssertionError>()),
      reason: 'verses are counted from one',
    );
    expect(
      () => Passage(verseStart: 5, verseEnd: 4, text: 'x'),
      throwsA(isA<AssertionError>()),
      reason: 'the range must not be inverted',
    );
  });

  test('a page takes its passages in reading order', () {
    final page = TabPage(
      title: 'John 1:3–5',
      subtitle: 'The Gospel according to John',
      passages: [single, range],
    );
    expect(page.title, 'John 1:3–5');
    expect(page.subtitle, 'The Gospel according to John');
    expect(page.passages, [single, range]);
  });

  test('a page may omit its subtitle', () {
    final page = TabPage(title: 'Notes', passages: [single]);
    expect(page.subtitle, isNull);
  });

  test('page passages are defensively copied and unmodifiable', () {
    final passages = <Passage>[single];
    final page = TabPage(title: 'John 1', passages: passages);
    passages.clear();
    expect(page.passages, [single], reason: 'the original is not shared');
    expect(() => page.passages.clear(), throwsUnsupportedError);
  });
}
