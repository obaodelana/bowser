import 'package:bowser/data/fixtures.dart';
import 'package:bowser/ui/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('history branches, and a space switch resets it', () {
    final container = ProviderContainer.test();
    final history = container.read(readingHistoryProvider.notifier);
    expect(container.read(readingHistoryProvider).current, 'john');

    history.select('psalm');
    history.select(null);
    history.back();
    expect(container.read(readingHistoryProvider).current, 'psalm');
    history.select('genesis');
    expect(container.read(readingHistoryProvider).canGoForward, isFalse);

    container
        .read(studySessionProvider.notifier)
        .selectSpace('psalms-and-prayer');
    expect(container.read(readingHistoryProvider).current, 'psalm');
    expect(container.read(readingHistoryProvider).canGoBack, isFalse);
  });

  test('selection and history update the active tab in the session', () {
    final container = ProviderContainer.test();
    final history = container.read(readingHistoryProvider.notifier);
    history.select('commentary');
    expect(container.read(activeSpaceProvider).activeTabId, 'commentary');
    expect(container.read(activeTabProvider)?.title, isNull);
    expect(container.read(documentProvider), same(documents['commentary']));

    history.back();
    expect(container.read(activeSpaceProvider).activeTabId, 'john');
    history.forward();
    expect(container.read(activeSpaceProvider).activeTabId, 'commentary');
    history.select(null);
    expect(container.read(activeTabProvider), isNull);
    expect(container.read(documentProvider), isNull);
  });

  test('switching spaces preserves each space active tab in memory only', () {
    final container = ProviderContainer.test();
    final history = container.read(readingHistoryProvider.notifier);
    history.select('romans');
    container
        .read(studySessionProvider.notifier)
        .selectSpace('psalms-and-prayer');
    container.read(studySessionProvider.notifier).selectSpace('gospel-of-john');
    expect(container.read(activeSpaceProvider).activeTabId, 'romans');
    expect(container.read(readingHistoryProvider).current, 'romans');
    expect(container.read(readingHistoryProvider).canGoBack, isFalse);

    final fresh = ProviderContainer.test();
    expect(fresh.read(readingHistoryProvider).current, 'john');
  });

  test('sample links open through the session of the current space', () {
    final container = ProviderContainer.test();
    final history = container.read(readingHistoryProvider.notifier);
    container
        .read(studySessionProvider.notifier)
        .selectSpace('psalms-and-prayer');
    history.select('genesis');
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.id), [
      'psalm',
      'genesis',
    ]);
    expect(container.read(activeSpaceProvider).activeTabId, 'genesis');
    expect(container.read(documentProvider)?.heading, 'The beginning');

    history.select('missing');
    expect(container.read(activeSpaceProvider).activeTabId, 'genesis');
  });

  test('theme toggles', () {
    final container = ProviderContainer.test();
    expect(container.read(darkModeProvider), isFalse);
    container.read(darkModeProvider.notifier).toggle();
    expect(container.read(darkModeProvider), isTrue);
  });
}
