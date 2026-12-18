import 'package:bowser/data/book_names.dart';
import 'package:bowser/data/book_pack.dart';
import 'package:flutter_test/flutter_test.dart';

/// The language pack: the search vocabulary and display names, keyed by
/// book id. Missing packs and unknown codes must degrade, never throw.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled English pack names the whole canon', () async {
    final pack = await loadBookPack('eng');
    expect(pack.knows('gen'), isTrue);
    expect(pack.nameFor('gen', fallback: ''), 'Genesis');
    expect(pack.abbreviationsFor('gen', fallback: const []), contains('ge'));
    // Split-volume aliases stay shared, so bare 'samuel' surfaces both.
    expect(pack.knows('1sam'), isTrue);
    expect(
      pack.abbreviationsFor('1sam', fallback: const []),
      contains('samuel'),
    );
    // Apocrypha is named too, even though the bundled editions are 66-book.
    expect(pack.nameFor('1macc', fallback: ''), '1 Maccabees');
  });

  test('an unknown language answers an empty pack', () async {
    final pack = await loadBookPack('zz');
    expect(pack.knows('gen'), isFalse);
    expect(pack.nameFor('gen', fallback: 'Gen'), 'Gen');
    expect(pack.abbreviationsFor('gen', fallback: const ['gen']), ['gen']);
  });

  test('parse ignores malformed entries instead of throwing', () {
    final pack = BookNames.parse('''
      {"books": {
        "gen": {"name": "Genesis", "abbr": ["ge"]},
        "bad": {"name": 3},
        "worse": "not even an object"
      }}
    ''');
    expect(pack.knows('gen'), isTrue);
    expect(pack.knows('bad'), isFalse);
    expect(pack.knows('worse'), isFalse);
  });

  test('a malformed pack fails parsing; the loader degrades instead', () {
    expect(
      () => BookNames.parse('{"books": "nope"}'),
      throwsFormatException,
      reason: 'parse is strict; loadBookPack is the safety net',
    );
  });
}
