import '../models/search_index.dart';
import '../models/verse_hit.dart';
import 'fixtures.dart';
import 'search/fts_query.dart';

/// The in-memory [SearchIndex] for the web preview and widget tests: the
/// shipped fixture chapters are the corpus, matched token-by-token in
/// Dart (every token must occur, the same plain-mode AND the real index
/// applies). Hits answer in canonical reading order; there is no bm25
/// here, so every hit reports a neutral score. Every translation id
/// answers — the fake databases serve the same fixture text for any
/// resource, so scoping by translation is a no-op here, honestly.
final class FakeSearchIndex implements SearchIndex {
  FakeSearchIndex();

  /// The chapters the fake databases carry text for, in canonical book
  /// order (the ranking's book/chapter/verse tiebreak order).
  static const _shippedChapters = <(String, int, String)>[
    ('gen', 1, 'genesis'),
    ('ps', 23, 'psalm'),
    ('john', 1, 'john'),
    ('rom', 8, 'romans'),
  ];

  static List<(String, int, int, int, String)> _corpus() {
    final rows = <(String, int, int, int, String)>[];
    for (final (bookId, chapter, key) in _shippedChapters) {
      final page = pages[key];
      if (page != null) {
        for (final passage in page.passages) {
          rows.add((bookId, chapter, passage.start, passage.end, passage.text));
        }
      }
    }
    return rows;
  }

  @override
  Future<List<VerseHit>> search(
    String raw, {
    required String sourceId,
    int limit = 8,
  }) async {
    final tokens = tokensOf(raw);
    if (tokens.isEmpty) return const [];
    final hits = <VerseHit>[];
    for (final (bookId, chapter, start, end, text) in _corpus()) {
      final lower = text.toLowerCase();
      if (tokens.every(lower.contains)) {
        hits.add(
          VerseHit(
            sourceId: sourceId,
            bookId: bookId,
            chapter: chapter,
            verseStart: start,
            verseEnd: end,
            score: 0,
          ),
        );
        if (hits.length >= limit) break;
      }
    }
    return hits;
  }

  final _shas = <String, String>{};

  @override
  Future<void> install({
    required String id,
    required String path,
    required String contentSha256,
  }) async {
    _shas[id] = contentSha256;
  }

  @override
  Future<void> remove(String id) async {
    _shas.remove(id);
  }

  @override
  Future<Map<String, String>> indexedShas() async => _shas;

  @override
  Future<void> close() async {}
}
