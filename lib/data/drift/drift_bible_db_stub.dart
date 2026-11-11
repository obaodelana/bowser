import '../../models/bible_db.dart';
import '../../models/passage.dart';

/// The web arm of the real [BibleDB] — a compile-time stub only. Canonical
/// sqlite files need `dart:ffi`, which the web does not have; the provider
/// layer answers the in-memory `FakeBibleDB` on the web before this is ever
/// called. It exists so web builds type-check the same call sites as native
/// ones — hence the full static shape, right down to [close].
final class DriftBibleDB implements BibleDB {
  const DriftBibleDB._();

  static Future<DriftBibleDB> open(String path) async => throw UnsupportedError(
    'SQLite translations are native-only; the web preview answers the '
    'in-memory fake.',
  );

  void close() {}

  @override
  Future<List<Book>> books() async => throw UnsupportedError('web stub');

  @override
  Future<List<int>> chapters(String bookId) async =>
      throw UnsupportedError('web stub');

  @override
  Future<List<int>> verses(String bookId, int chapter) async =>
      throw UnsupportedError('web stub');

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async =>
      throw UnsupportedError('web stub');

  @override
  Future<Map<String, String>> meta() async =>
      throw UnsupportedError('web stub');
}
