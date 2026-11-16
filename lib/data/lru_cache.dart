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
///
/// A cache may also be bounded by *weight* rather than by count alone:
/// [weigh] measures a resolved value and [weightBudget] caps the sum. The
/// weight is only known once a value has arrived, so the budget is applied
/// at that moment; the count bound always applies.
final class LruFutureCache<K, V> {
  LruFutureCache(this.capacity, {this.weigh, this.weightBudget})
    : assert(capacity > 0);

  final int capacity;

  /// The size of a resolved value, in whatever unit [weightBudget] counts.
  /// Null means values are not weighed: the cache is bounded by count only.
  final int Function(V value)? weigh;

  /// The total weight the cache may hold. Null means unbounded by weight.
  final int? weightBudget;

  /// Dart's default map is insertion-ordered; remove-and-reinsert is the
  /// recency mark.
  final LinkedHashMap<K, Future<V>> _entries = LinkedHashMap();

  /// The weight of each resolved entry, and their sum.
  final Map<K, int> _weights = {};
  int _weight = 0;

  Future<V>? lookup(K key) {
    final value = _entries.remove(key);
    if (value == null) return null;
    _entries[key] = value;
    return value;
  }

  void put(K key, Future<V> value) {
    _forget(key);
    _entries[key] = value;
    _track(key, value);
    _evict();
  }

  void remove(K key) => _forget(key);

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

  /// Drops [key]'s entry and the weight it carried.
  void _forget(K key) {
    _entries.remove(key);
    final weight = _weights.remove(key);
    if (weight != null) _weight -= weight;
  }

  /// Weighs [future] once it resolves, then brings the cache back inside
  /// its budget.
  void _track(K key, Future<V> future) {
    final weigh = this.weigh;
    if (weigh == null) return;
    unawaited(
      future.then<void>(
        (value) {
          // The entry may have been evicted or replaced while it was
          // pending; only the live one is weighed.
          if (!identical(_entries[key], future)) return;
          final weight = weigh(value);
          final previous = _weights[key];
          if (previous != null) _weight -= previous;
          _weights[key] = weight;
          _weight += weight;
          _evict();
        },
        // A failed read carries no weight: the entry is evicted by the
        // error path, and this handler keeps the failure off the
        // unawaited future.
        onError: (Object _, StackTrace _) {},
      ),
    );
  }

  /// Drops the oldest entries until the cache fits its budget. The newest
  /// entry always survives: a single value heavier than the whole budget
  /// is still cached once.
  void _evict() {
    while (_entries.length > capacity ||
        (weightBudget != null && _weight > weightBudget!)) {
      if (_entries.length <= 1) break;
      _forget(_entries.keys.first);
    }
  }
}
