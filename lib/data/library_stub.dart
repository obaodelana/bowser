// The web arm of the library: the app never opens a real file on the web
// (the provider answers FakeBibleDB before reaching the library). Keeping a
// same-shaped stub means web builds type-check — and fail loudly at
// runtime instead of silently answering nothing, which would hide bugs
// behind a working-looking app.
library;

const libraryUserVersion = 4;

/// The canonical schema is owned by `library_io.dart` (the builder is a
/// native tool); web never runs it.
const librarySchema = '';

final class LibraryMergeResult {
  const LibraryMergeResult.merged(this.id) : ok = true, reason = null;

  const LibraryMergeResult.refused(this.id, this.reason) : ok = false;

  final String? id;
  final bool ok;
  final String? reason;
}

final class Library {
  Library._();

  /// The web arm is a compile-time fixture; the real work happens on the
  /// native arm where sqlite is available.
  static Library open(String path, {List<String> sources = const []}) {
    throw UnsupportedError('the library is not available on web');
  }

  static void rebuild(String path, List<String> sources) {
    throw UnsupportedError('the library is not available on web');
  }

  List<dynamic> installed() => const [];

  Map<String, String>? meta(String translationId) => null;

  List<dynamic> query(String query, [List<Object?> values = const []]) =>
      const [];

  void close() {}
}
