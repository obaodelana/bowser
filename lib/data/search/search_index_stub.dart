import '../../models/search_index.dart';
import '../../models/verse_hit.dart';

/// The web arm of the verse search index — a compile-time stub only. The
/// real FTS5 index needs `dart:ffi`-backed sqlite, which the web does not
/// have; the provider layer answers the in-memory `FakeSearchIndex` on
/// the web before this is ever called. It exists so web builds type-check
/// the same call sites as native ones — hence the full static shape.
final class SearchIndexImpl implements SearchIndex {
  const SearchIndexImpl._();

  static Future<SearchIndexImpl?> open(
    String path,
    List<SourceTranslation> sources,
  ) async => throw UnsupportedError(
    'The FTS5 search index is native-only; the web preview answers the '
    'in-memory fake.',
  );

  @override
  Future<List<VerseHit>> search(
    String raw, {
    required String sourceId,
    int limit = 20,
  }) async => throw UnsupportedError('web stub');

  @override
  Future<void> install({
    required String id,
    required String path,
    required String contentSha256,
    required String language,
  }) async => throw UnsupportedError('web stub');

  @override
  Future<void> remove(String id) async => throw UnsupportedError('web stub');

  @override
  Future<Map<String, String>> indexedShas() async =>
      throw UnsupportedError('web stub');

  @override
  Future<void> close() async {}
}
