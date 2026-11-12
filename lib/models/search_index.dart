import 'verse_hit.dart';

/// The verse keyword-search seam, after `BibleDB`'s pattern: state and UI
/// speak only this interface; implementations (FTS5 io arm, web stub,
/// in-memory fake) live in the data layer behind the
/// `data/search/search_index.dart` platform gateway.
abstract interface class SearchIndex {
  /// The verse rows matching [raw] (plain-mode AND query, final token
  /// completed by prefix — see `data/search/fts_query.dart`), scoped to
  /// the one [sourceId] translation, ranked by bm25 score then canonically
  /// (book order, chapter, verse), capped at [limit]. Query tokens pass
  /// through the source's own normalizer, so KJV queries reach the archaic
  /// forms the feed normalized.
  Future<List<VerseHit>> search(
    String raw, {
    required String sourceId,
    int limit = 20,
  });

  /// Replaces [id]'s documents with the verse rows of the canonical
  /// published file at [path], stamped with [contentSha256] — the
  /// staleness marker later reconciliations compare against. [language]
  /// keys both the feed's text normalization and the query-side dispatch,
  /// so English earns the archaic normalizer and everything else stays
  /// identity. One transaction, verified before commit.
  Future<void> install({
    required String id,
    required String path,
    required String contentSha256,
    required String language,
  });

  /// Drops [id]'s documents — a translation removed from the index.
  Future<void> remove(String id);

  /// The indexed sources' content stamps, by source id — the delta a
  /// reconciliation computes against.
  Future<Map<String, String>> indexedShas();

  Future<void> close();
}

/// One installed translation as the index reconciliation sees it: its
/// identity, its published file, the content stamp that drives re-indexing,
/// and its language (ISO code) for the tokenizer identity — every installed
/// translation being English earns the Porter stemmer, anything else keeps
/// plain unicode61 (the guide's rule: never an English stemmer for other
/// languages).
final class SourceTranslation {
  const SourceTranslation({
    required this.id,
    required this.path,
    required this.contentSha256,
    this.language = 'eng',
  });

  final String id;
  final String path;
  final String contentSha256;
  final String language;
}
