import 'dart:convert';

/// One book's display data from a language pack.
typedef BookNameEntry = ({String name, List<String> abbr});

/// Per-language book display data: names and search abbreviations keyed by
/// book id (the lowercase source code, 'gen', '1sam'). A pack is data, not
/// code — adding a language means dropping
/// `assets/book-names/<language>.json`, never touching Dart.
///
/// Pure Dart: both the app (via [loadBookPack] in `book_pack.dart`) and the
/// publisher tool (via `dart:io`) share this class.
///
/// Unknown codes degrade gracefully: callers fall back to whatever the
/// translation file carries (usually the raw code), so a book missing from
/// the pack stays openable and findable by its code.
final class BookNames {
  const BookNames(this._entries);

  /// The pack to use when no pack file exists — every lookup falls back.
  const BookNames.empty() : _entries = const {};

  final Map<String, BookNameEntry> _entries;

  /// Parses a pack's JSON: `{"books": {"gen": {"name": "Genesis", "abbr":
  /// ["ge", "gn"]}}}`.
  static BookNames parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('book pack must be a JSON object');
    }
    final books = decoded['books'];
    if (books is! Map<String, Object?>) {
      throw const FormatException('book pack needs a "books" object');
    }
    final entries = <String, BookNameEntry>{
      for (final MapEntry(key: code, value: entry) in books.entries)
        if (entry is Map<String, Object?> &&
            entry['name'] is String &&
            entry['abbr'] is List)
          code: (
            name: entry['name'] as String,
            abbr: (entry['abbr'] as List).cast<String>().toList(),
          ),
    };
    return BookNames(entries);
  }

  /// The display name for [bookId], or [fallback] when the pack does not
  /// know the book.
  String nameFor(String bookId, {required String fallback}) =>
      _entries[bookId]?.name ?? fallback;

  /// The search abbreviations for [bookId], or [fallback] when the pack
  /// does not know the book.
  List<String> abbreviationsFor(
    String bookId, {
    required List<String> fallback,
  }) => _entries[bookId]?.abbr ?? fallback;

  /// Whether the pack carries [bookId].
  bool knows(String bookId) => _entries.containsKey(bookId);
}
