import 'package:bowser/data/lru_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lookup answers stored values and misses when absent', () async {
    final cache = LruFutureCache<String, int>(2)..put('a', Future.value(1));
    expect(await cache.lookup('a'), 1);
    expect(cache.lookup('b'), isNull);
  });

  test(
    'inserting past capacity evicts the least recently used entry',
    () async {
      final cache = LruFutureCache<String, int>(2)
        ..put('a', Future.value(1))
        ..put('b', Future.value(2))
        ..put('c', Future.value(3));
      expect(cache.lookup('a'), isNull);
      expect(await cache.lookup('b'), 2);
      expect(await cache.lookup('c'), 3);
    },
  );

  test(
    'a lookup refreshes recency and spares the entry from eviction',
    () async {
      final cache = LruFutureCache<String, int>(2)
        ..put('a', Future.value(1))
        ..put('b', Future.value(2));
      expect(await cache.lookup('a'), 1);
      cache.put('c', Future.value(3));
      expect(await cache.lookup('a'), 1);
      expect(cache.lookup('b'), isNull);
    },
  );

  test('re-putting an existing key refreshes its recency', () async {
    final cache = LruFutureCache<String, int>(2)
      ..put('a', Future.value(1))
      ..put('b', Future.value(2))
      ..put('a', Future.value(9));
    cache.put('c', Future.value(3));
    expect(await cache.lookup('a'), 9);
    expect(cache.lookup('b'), isNull);
  });

  test('remove drops an entry outright', () {
    final cache = LruFutureCache<String, int>(2)
      ..put('a', Future.value(1))
      ..remove('a');
    expect(cache.lookup('a'), isNull);
  });

  test('putIfAbsent answers the same pending future to concurrent callers', () {
    var calls = 0;
    final cache = LruFutureCache<String, int>(2);
    final first = cache.putIfAbsent('k', () async {
      calls++;
      return 7;
    });
    final second = cache.putIfAbsent('k', () async {
      calls++;
      return 7;
    });
    expect(identical(first, second), isTrue);
    expect(calls, 1);
  });

  test(
    'a completed future keeps answering without re-running create',
    () async {
      var calls = 0;
      final cache = LruFutureCache<String, int>(2);
      Future<int> create() async {
        calls++;
        return 7;
      }

      await cache.putIfAbsent('k', create);
      expect(await cache.putIfAbsent('k', create), 7);
      expect(calls, 1);
    },
  );

  test('a failing future is evicted so the next call retries', () async {
    var calls = 0;
    final cache = LruFutureCache<String, int>(2);
    Future<int> failing() async {
      calls++;
      throw StateError('boom');
    }

    await expectLater(
      cache.putIfAbsent('k', failing),
      throwsA(isA<StateError>()),
    );
    // Let the evict-on-error callback run.
    await Future<void>.delayed(Duration.zero);
    expect(
      await cache.putIfAbsent('k', () async {
        calls++;
        return 7;
      }),
      7,
    );
    expect(calls, 2);
  });

  test('a settled success future survives until capacity evicts it', () async {
    var calls = 0;
    final cache = LruFutureCache<String, int>(2);
    Future<int> create() async {
      calls++;
      return calls;
    }

    await cache.putIfAbsent('a', create);
    await cache.putIfAbsent('b', create);
    await cache.putIfAbsent('c', create); // evicts 'a'
    expect(await cache.putIfAbsent('a', create), 4);
    expect(calls, 4);
  });

  test('a weight budget evicts the oldest entries', () async {
    final cache =
        LruFutureCache<String, int>(
            10,
            weigh: (value) => value,
            weightBudget: 5,
          )
          ..put('a', Future.value(3))
          ..put('b', Future.value(3));
    // Let the weights settle.
    await Future<void>.delayed(Duration.zero);
    // Together they weigh 6 — over the budget of 5, so the oldest went.
    expect(cache.lookup('a'), isNull);
    expect(cache.lookup('b'), isNotNull);
  });

  test('a value heavier than the whole budget still stays cached', () async {
    final cache = LruFutureCache<String, int>(
      10,
      weigh: (value) => value,
      weightBudget: 1,
    )..put('a', Future.value(9));
    await Future<void>.delayed(Duration.zero);
    expect(await cache.lookup('a'), 9);
  });
}
