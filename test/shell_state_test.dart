import 'package:bowser/data/fixtures.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('selection updates the active tab in the session', () {
    final container = ProviderContainer.test();
    container.read(studySessionProvider.notifier).selectTab('commentary');
    expect(container.read(activeSpaceProvider).activeTabId, 'commentary');
    expect(container.read(activeTabProvider)?.title, isNull);
    expect(container.read(pageProvider), same(pages['commentary']));

    container.read(studySessionProvider.notifier).selectTab(null);
    expect(container.read(activeTabProvider), isNull);
    expect(container.read(pageProvider), isNull);
  });

  test('switching spaces preserves each space active tab in memory only', () {
    final container = ProviderContainer.test();
    final session = container.read(studySessionProvider.notifier);
    session.selectTab('romans');
    session.selectSpace('psalms-and-prayer');
    expect(container.read(activeSpaceProvider).activeTabId, 'psalm');
    session.selectSpace('gospel-of-john');
    expect(container.read(activeSpaceProvider).activeTabId, 'romans');

    final fresh = ProviderContainer.test();
    expect(fresh.read(activeSpaceProvider).activeTabId, 'john');
  });

  test('reference links open into the current space only', () {
    final container = ProviderContainer.test();
    final session = container.read(studySessionProvider.notifier);
    session.selectSpace('psalms-and-prayer');
    session.openTab(fixtureLinkTabs[3]);
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.id), [
      'psalm',
      'genesis',
    ]);
    expect(container.read(activeSpaceProvider).activeTabId, 'genesis');
    expect(container.read(pageProvider)?.title, 'Genesis 1');

    session.selectTab('missing');
    expect(container.read(activeSpaceProvider).activeTabId, 'genesis');

    // The other spaces are untouched by the link-open.
    session.selectSpace('gospel-of-john');
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.id), [
      'john',
      'psalm',
      'commentary',
      'romans',
      'genesis',
    ]);
    expect(container.read(activeSpaceProvider).activeTabId, 'john');
  });

  test('the reference menu serves link tabs resolved to destinations', () {
    final container = ProviderContainer.test();
    expect(
      container
          .read(tabDestinationsProvider)
          .map((destination) => destination.tab.id),
      ['john', 'psalm', 'romans', 'genesis'],
    );
    expect(
      container.read(tabDestinationsProvider).first.resourceName,
      'King James Version',
    );
  });

  test('theme toggles', () {
    final container = ProviderContainer.test();
    expect(container.read(darkModeProvider), isFalse);
    container.read(darkModeProvider.notifier).toggle();
    expect(container.read(darkModeProvider), isTrue);
  });
}
