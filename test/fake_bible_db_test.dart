import 'package:bowser/data/fake_bible_db.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake database's mock contract: real chapter bounds for every book,
/// deterministic verse bounds elsewhere, text only for the shipped
/// fixture chapters.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const db = FakeBibleDB();

  test('the fake catalog carries real chapter bounds', () async {
    expect((await db.chapters('gen')).length, 50);
    expect((await db.chapters('ps')).length, 150);
    expect((await db.chapters('rev')).last, 22);
    expect(await db.chapters('narnia'), isEmpty);
  });

  test(
    'verse bounds exist for every chapter, real text where loaded',
    () async {
      expect(await db.verses('gen', 2), isNotEmpty);
      expect(await db.verses('gen', 51), isEmpty);
      expect(await db.verses('narnia', 1), isEmpty);
      // Loaded chapters bound at their shipped text.
      final john1 = await db.verses('john', 1);
      expect(john1.first, 1);
      expect(john1, everyElement(inExclusiveRange(0, 15)));
      expect(
        (await db.verseRows('john', 1)).first.text,
        contains('In the beginning'),
      );
      expect(await db.verseRows('gen', 2), isEmpty);
    },
  );
}
