import 'package:bowser/models/passage.dart';
import 'package:bowser/ui/reader/scripture_paragraph.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('verses without a paragraph marker fold into the previous block', () {
    const passages = [
      Passage(
        start: 1,
        end: 1,
        text: '<p/>In the beginning God created.',
        heading: 'The Creation',
      ),
      Passage(start: 2, end: 2, text: 'Now the earth was formless.'),
      Passage(
        start: 3,
        end: 3,
        text: '<p/>And God said, “Let there be light.”',
      ),
      Passage(start: 4, end: 4, text: 'And God saw that the light was good.'),
      Passage(
        start: 5,
        end: 5,
        text: '<p/>And there was evening and there was morning.',
        heading: 'The First Day',
      ),
    ];

    final blocks = groupScripturePassages(passages);
    expect(blocks, hasLength(3));
    expect(blocks[0].heading, 'The Creation');
    expect(blocks[0].passages.map((p) => p.start), [1, 2]);
    expect(blocks[0].end, 2);
    expect(blocks[1].heading, isNull);
    expect(blocks[1].passages.map((p) => p.start), [3, 4]);
    expect(blocks[2].heading, 'The First Day');
    expect(blocks[2].passages.map((p) => p.start), [5]);
  });

  test('a page without paragraph markers keeps one block per passage', () {
    const passages = [
      Passage(start: 1, end: 1, text: 'First verse.'),
      Passage(start: 2, end: 2, text: 'Second verse.'),
      Passage(start: 3, end: 4, text: 'A passage spanning two verses.'),
    ];

    final blocks = groupScripturePassages(passages);
    expect(blocks, hasLength(3));
    expect(blocks.map((block) => (block.start, block.end)), [
      (1, 1),
      (2, 2),
      (3, 4),
    ]);
  });
}
