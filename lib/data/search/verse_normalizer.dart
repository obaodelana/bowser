/// The verse-text normalizer — the archaic-morphology layer the FTS plan's
/// fast-follow designed. One source of truth, two call sites: the io arm
/// registers it as a scalar SQL function so the feed stays
/// `INSERT ... SELECT` (normalize → tokenize), and the search path applies
/// it to query tokens before quoting. The fake index normalizes both sides
/// with it too, so the web preview and tests see the same recall.
///
/// Every rule is applied identically at feed and query time, so matching is
/// always self-consistent; the rules only earn *cross-form* unification
/// (`believeth` ↔ `believe`). Porter (the FTS tokenizer) runs after this
/// and regularizes the remaining modern inflections.
library;

/// The rule-set identity recorded in `search_config` (`normalizer`): any
/// change here must bump this so reconciliation wipes and rebuilds —
/// stale normalized feeds would silently split the vocabulary.
const archaicEngNormalizerVersion = 'archaic-eng-v1';

/// The normalizer for [language]: the archaic English rule set for `'eng'`,
/// identity for every other language (the guide's rule — never an English
/// stemmer for other languages). Shared by the SQL feed function and the
/// query path, so both sides of the index speak the same vocabulary.
VerseNormalizer verseNormalizerFor(String language) => language == 'eng'
    ? const ArchaicEnglishNormalizer()
    : const VerseNormalizer.identity();

/// Normalizes one word for indexing/matching.
abstract class VerseNormalizer {
  const VerseNormalizer();

  /// Passes words through untouched — the normalizer for every
  /// non-English language.
  const factory VerseNormalizer.identity() = _IdentityNormalizer;

  String normalize(String word);

  /// Normalizes whole verse text for the feed: every word through
  /// [normalize], joined by single spaces. Punctuation drops — the FTS
  /// tokenizer would split it away anyway, and the indexed text is never
  /// read back (the contentless table only serves MATCH).
  String normalizeText(String text) => text
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .map(normalize)
      .where((word) => word.isNotEmpty)
      .join(' ');
}

final class _IdentityNormalizer extends VerseNormalizer {
  const _IdentityNormalizer();

  @override
  String normalize(String word) => word.toLowerCase();
}

/// The Early-Modern-English rule set: an irregular-word dictionary first,
/// then the verb/person suffix strips. The strip leaves a pseudo-stem that
/// Porter then regularizes (`believeth` → `believ` → porter → `believ`,
/// the same stem `believe` reaches), which is why the strips can stay this
/// crude — Porter does the careful work.
final class ArchaicEnglishNormalizer extends VerseNormalizer {
  const ArchaicEnglishNormalizer();

  /// Whole-word rewrites Porter cannot reach: archaic function words and
  /// the `-eth`/`-st` forms whose strip-then-porter stem would diverge
  /// from the modern form's stem (`cometh` strips to `com`, but Porter
  /// keeps `come`'s final `e` — only the dictionary can unify those).
  /// Modern irregulars Porter misses join the same table (`said`, `men`).
  static const _irregular = <String, String>{
    // Archaic function words (2nd/3rd person, pronouns).
    'hath': 'have', 'hast': 'have', 'has': 'have',
    'doth': 'do', 'dost': 'do', 'does': 'do',
    'didst': 'did',
    'art': 'are',
    'wast': 'were', 'wert': 'were',
    'shalt': 'shall', 'wilt': 'will',
    'thee': 'you', 'thou': 'you', 'ye': 'you',
    'thy': 'your', 'thine': 'your',
    // -eth verbs whose pseudo-stem diverges from the modern form's stem.
    'cometh': 'come', 'came': 'come',
    'giveth': 'give', 'liveth': 'live', 'moveth': 'move',
    'maketh': 'make', 'taketh': 'take',
    'loveth': 'love', 'saveth': 'save', 'shaketh': 'shake',
    'walketh': 'walk', 'drinketh': 'drink', 'standeth': 'stand',
    'goeth': 'go', 'goes': 'go',
    'lovest': 'love', 'goest': 'go', 'sayest': 'say', 'hatest': 'hate',
    'couldst': 'could', 'shouldst': 'should',
    // Modern irregulars Porter misses.
    'said': 'say', 'saith': 'say',
    'men': 'man', 'mice': 'mouse',
    'children': 'child', 'brethren': 'brother',
    'spake': 'spoke',
  };

  /// Strips a verb/person suffix when what remains is long enough. The
  /// asymmetric guards (`-eth` ≥3, `-est` ≥4) block the false positives
  /// Porter would otherwise fuse: `digest`→`dig`, `priest`→`pri`,
  /// `best`→`b`. There is deliberately no `-st` rule: `against`→`again`
  /// would fuse a preposition with a common adverb.
  @override
  String normalize(String word) {
    final lower = word.toLowerCase();
    final irregular = _irregular[lower];
    if (irregular != null) return irregular;
    if (lower.endsWith('eth') && lower.length - 3 >= 3) {
      return lower.substring(0, lower.length - 3);
    }
    if (lower.endsWith('est') && lower.length - 3 >= 4) {
      return lower.substring(0, lower.length - 3);
    }
    return lower;
  }
}
