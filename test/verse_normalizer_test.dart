import 'package:bowser/data/search/verse_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

/// The archaic-English normalizer's golden behavior: the irregular
/// dictionary, the suffix strips with their asymmetric guards, and the
/// documented residue. The strip leaves pseudo-stems Porter then
/// regularizes — the cross-form unification itself (`believeth` ↔
/// `believe`) is pinned end-to-end against real Porter in
/// `search_index_test.dart`.
void main() {
  const normalizer = ArchaicEnglishNormalizer();

  test('archaic function words rewrite to their modern forms', () {
    expect(normalizer.normalize('hath'), 'have');
    expect(normalizer.normalize('hast'), 'have');
    expect(normalizer.normalize('doth'), 'do');
    expect(normalizer.normalize('dost'), 'do');
    expect(normalizer.normalize('didst'), 'did');
    expect(normalizer.normalize('art'), 'are');
    expect(normalizer.normalize('wast'), 'were');
    expect(normalizer.normalize('wert'), 'were');
    expect(normalizer.normalize('shalt'), 'shall');
    expect(normalizer.normalize('wilt'), 'will');
    expect(normalizer.normalize('thee'), 'you');
    expect(normalizer.normalize('thou'), 'you');
    expect(normalizer.normalize('ye'), 'you');
    expect(normalizer.normalize('thy'), 'your');
    expect(normalizer.normalize('thine'), 'your');
    // Modern spellings pass through untouched, so both sides of the index
    // agree on them.
    expect(normalizer.normalize('have'), 'have');
    expect(normalizer.normalize('you'), 'you');
  });

  test('-eth verbs whose strip-then-Porter stem diverges are mapped whole', () {
    // 'cometh' strips to 'com', but Porter keeps 'come''s final e —
    // only the dictionary can unify the pair.
    expect(normalizer.normalize('cometh'), 'come');
    expect(normalizer.normalize('came'), 'come');
    expect(normalizer.normalize('giveth'), 'give');
    expect(normalizer.normalize('liveth'), 'live');
    expect(normalizer.normalize('moveth'), 'move');
    expect(normalizer.normalize('maketh'), 'make');
    expect(normalizer.normalize('taketh'), 'take');
    expect(normalizer.normalize('loveth'), 'love');
    expect(normalizer.normalize('saveth'), 'save');
    expect(normalizer.normalize('shaketh'), 'shake');
    expect(normalizer.normalize('goeth'), 'go');
    expect(normalizer.normalize('goes'), 'go');
    expect(normalizer.normalize('does'), 'do');
    expect(normalizer.normalize('has'), 'have');
  });

  test('the -eth strip leaves a pseudo-stem for Porter to regularize', () {
    expect(normalizer.normalize('runneth'), 'runn');
    expect(normalizer.normalize('knoweth'), 'know');
    expect(normalizer.normalize('heareth'), 'hear');
    expect(normalizer.normalize('followeth'), 'follow');
    expect(normalizer.normalize('believeth'), 'believ');
    // The ≥3 guard: short remainders keep their suffix.
    expect(normalizer.normalize('beth'), 'beth');
    expect(normalizer.normalize('seth'), 'seth');
    expect(normalizer.normalize('elizabeth'), 'elizab');
  });

  test('the -est strip guards block the false positives', () {
    expect(normalizer.normalize('holiest'), 'holi');
    expect(normalizer.normalize('believest'), 'believ');
    // Fewer than 4 characters would remain: no strip.
    expect(normalizer.normalize('digest'), 'digest');
    expect(normalizer.normalize('priest'), 'priest');
    expect(normalizer.normalize('best'), 'best');
    expect(normalizer.normalize('honest'), 'honest');
    // The documented residue: earnest strips to Porter's own 'earn' stem.
    expect(normalizer.normalize('earnest'), 'earn');
  });

  test(
    'there is deliberately no -st strip: against never fuses with again',
    () {
      expect(normalizer.normalize('against'), 'against');
      expect(normalizer.normalize('amongst'), 'amongst');
      // The 2nd-person -st forms the rule would have served sit in the
      // dictionary instead.
      expect(normalizer.normalize('couldst'), 'could');
      expect(normalizer.normalize('shouldst'), 'should');
      expect(normalizer.normalize('lovest'), 'love');
      expect(normalizer.normalize('goest'), 'go');
      expect(normalizer.normalize('sayest'), 'say');
      expect(normalizer.normalize('hatest'), 'hate');
    },
  );

  test('modern irregulars Porter misses rewrite to their base form', () {
    expect(normalizer.normalize('said'), 'say');
    expect(normalizer.normalize('saith'), 'say');
    expect(normalizer.normalize('men'), 'man');
    expect(normalizer.normalize('mice'), 'mouse');
    expect(normalizer.normalize('children'), 'child');
    expect(normalizer.normalize('brethren'), 'brother');
    expect(normalizer.normalize('spake'), 'spoke');
  });

  test(
    'feed text normalizes word by word, folding case and dropping marks',
    () {
      expect(
        normalizer.normalizeText('Hath, the LORD said? — And thou shalt see.'),
        'have the lord say and you shall see',
      );
      expect(normalizer.normalizeText('…'), '');
    },
  );

  test('non-English languages get the identity normalizer', () {
    for (final language in ['fra', 'deu', '']) {
      final normalizer = verseNormalizerFor(language);
      expect(normalizer.normalize('believeth'), 'believeth');
      expect(normalizer.normalize('Hath'), 'hath');
      expect(
        normalizer.normalizeText('Hath, the LORD said?'),
        'hath the lord said',
        reason: 'case folding still applies, no archaic rules',
      );
    }
    expect(verseNormalizerFor('eng'), isA<ArchaicEnglishNormalizer>());
  });
}
