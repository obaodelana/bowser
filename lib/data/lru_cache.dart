import 'dart:async';
import 'dart:collection';

/// A bounded map that evicts its least recently used entry once past
/// [capacity]. A lookup refreshes recency; inserting past capacity drops
/// the oldest entry. Values must not be null.
final class LruCache<K, V> {
  LruCache(this.capacity) : assert(capacity > 0);

  final int capacity;

  /// Dart's default map is insertion-ordered; remove-and-reinsert is the
  /// recency mark.
  final LinkedHashMap<K, V> _entries = LinkedHashMap();

  V? lookup(K key) {
    final value = _entries.remove(key);
    if (value == null) return null;
    _entries[key] = value;
    return value;
  }

  void put(K key, V value) {
    _entries.remove(key);
    _entries[key] = value;
    while (_entries.length > capacity) {
      _entries.remove(_entries.keys.first);
    }
  }

  void remove(K key) => _entries.remove(key);

  /// Returns the cached future for [key], running [create] and caching the
  /// pending future on a miss. Concurrent callers share one underlying call;
  /// a failing future is dropped so the next call retries.
  Future<V> putIfAbsent(K key, Future<V> Function() create) {
    final cached = lookup(key);
    if (cached != null) return cached;
    final pending = create();
    put(key, pending);
    pending.then((_) {}, onError: (Object _) => remove(key));
    return pending;
  }
}
