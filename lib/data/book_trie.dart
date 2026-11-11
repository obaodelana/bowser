/// A minimal prefix trie mapping normalized keys to values.
///
/// Keys are lowercase alphanumeric strings ('genesis', '1sam'); [valuesFor]
/// collects the values of every key sharing the query prefix, in insertion
/// order, deduplicated. The catalog index uses it to complete book names and
/// abbreviations; at Bible-reference scale it stays small and fast.
library;

import '../domain/models/bible_db.dart';

final class PrefixTrie<V> {
  final _TrieNode<V> _root = _TrieNode<V>();

  void add(String key, V value) {
    var node = _root;
    for (final char in key.split('')) {
      node = node.children.putIfAbsent(char, _TrieNode<V>.new);
    }
    if (!node.values.contains(value)) node.values.add(value);
  }

  Set<V> valuesFor(String prefix) {
    var node = _root;
    for (final char in prefix.split('')) {
      final next = node.children[char];
      if (next == null) return const {};
      node = next;
    }
    final values = <V>{};
    void visit(_TrieNode<V> node) {
      values.addAll(node.values);
      node.children.values.forEach(visit);
    }

    visit(node);
    return values;
  }
}

final class _TrieNode<V> {
  final Map<String, _TrieNode<V>> children = {};
  final List<V> values = [];
}

/// Normalizes raw reference text into a trie key: lowercase, letters and
/// digits only, so '1 Sam.' and '1 sam' collide into '1sam'.
String normalizeKey(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// The searchable book catalog: every book name and abbreviation indexed by
/// prefix, with the ranking the search menu needs — an exact name or alias
/// match first, then shorter names, then canonical order.
final class BookIndex {
  BookIndex(List<Book> books) {
    for (final book in books) {
      _byId[book.id] = book;
      _order[book.id] = _byId.length;
      _trie.add(normalizeKey(book.name), book.id);
      for (final alias in book.abbreviations) {
        _trie.add(normalizeKey(alias), book.id);
      }
    }
  }

  final _trie = PrefixTrie<String>();
  final _byId = <String, Book>{};
  final _order = <String, int>{};

  Book? byId(String id) => _byId[id];

  /// The books whose name or an abbreviation starts with [bookText],
  /// ranked for the menu.
  List<Book> matching(String bookText) {
    final key = normalizeKey(bookText);
    if (key.isEmpty) return const [];
    final books = [for (final id in _trie.valuesFor(key)) _byId[id]!];
    bool exact(Book book) =>
        normalizeKey(book.name) == key ||
        book.abbreviations.map(normalizeKey).contains(key);
    books.sort((a, b) {
      if (exact(a) != exact(b)) return exact(a) ? -1 : 1;
      final byLength =
          normalizeKey(a.name).length - normalizeKey(b.name).length;
      if (byLength != 0) return byLength;
      return _order[a.id]! - _order[b.id]!;
    });
    return books;
  }
}
