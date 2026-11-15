import 'dart:async';
import 'dart:collection';

/// A bounded cache of futures that evicts its least recently used entry
/// once past [capacity]. A lookup refreshes recency; inserting past
/// capacity drops the oldest entry.
///
/// Cached *futures*, not values: concurrent callers share one underlying
/// call, and a failing read is evicted so the next call retries. The
/// shared future completes with the failure too — every caller that
/// awaited it sees the same error.
final class LruFutureCache<K, V> {
  LruFutureCache(this.capacity) : assert(capacity > 0);

  final int capacity;

  /// Dart's default map is insertion-ordered; remove-and-reinsert is the
  /// recency mark.
  final LinkedHashMap<K, Future<V>> _entries = LinkedHashMap();

  Future<V>? lookup(K key) {
    final value = _entries.remove(key);
    if (value == null) return null;
    _entries[key] = value;
    return value;
  }

  void put(K key, Future<V> value) {
    _entries.remove(key);
    _entries[key] = value;
    while (_entries.length > capacity) {
      _entries.remove(_entries.keys.first);
    }
  }

  void remove(K key) => _entries.remove(key);

  /// Returns the cached future for [key], running [create] and caching the
  /// pending future on a miss. Concurrent callers share one underlying
  /// call; a failure evicts the entry so the next call retries.
  Future<V> putIfAbsent(K key, Future<V> Function() create) {
    final cached = lookup(key);
    if (cached != null) return cached;
    final completer = Completer<V>();
    put(key, completer.future);
    unawaited(
      create().then(
        completer.complete,
        onError: (Object error, StackTrace st) {
          // Evict synchronously in the error path, then deliver the failure
          // to every caller awaiting the shared future.
          if (identical(_entries[key], completer.future)) remove(key);
          completer.completeError(error, st);
        },
      ),
    );
    return completer.future;
  }
}
