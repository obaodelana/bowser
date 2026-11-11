import 'package:bowser/data/fixtures.dart';
import 'package:bowser/domain/models/tab.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _genesisAnchor = StudyTab(
  title: 'Genesis 1',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'genesis', chapter: 1),
);

void main() {
  test('selection updates the active tab in the session', () {
    final container = ProviderContainer.test();
    container.read(studySessionProvider.notifier).selectTab('commentary');
    expect(container.read(activeSpaceProvider).activeTabId, 'commentary');
    expect(
      container.read(activeTabProvider)?.currentStudyTab.title,
      'Matthew Henry',
    );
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
    session.openTab(_genesisAnchor);
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.uuid), [
      'psalm',
      'sample-0',
    ], reason: 'a link without an open tab joins the space as a new tab');
    expect(
      container.read(activeSpaceProvider).activeTab?.currentStudyTab.title,
      'Genesis 1',
    );
    expect(container.read(pageProvider)?.title, 'Genesis 1');

    session.selectTab('missing');
    expect(container.read(activeSpaceProvider).activeTabId, 'sample-0');

    // Opening the same anchor again reselects the existing tab.
    session.openTab(_genesisAnchor);
    expect(container.read(activeSpaceProvider).tabs.length, 2);

    // The other spaces are untouched by the link-open.
    session.selectSpace('gospel-of-john');
    expect(container.read(activeSpaceProvider).tabs.map((tab) => tab.uuid), [
      'john',
      'psalm',
      'commentary',
      'romans',
      'genesis',
    ]);
    expect(container.read(activeSpaceProvider).activeTabId, 'john');
  });

  test('theme toggles', () {
    final container = ProviderContainer.test();
    expect(container.read(darkModeProvider), isFalse);
    container.read(darkModeProvider.notifier).toggle();
    expect(container.read(darkModeProvider), isTrue);
  });

  test('search history records at chapter granularity', () {
    final container = ProviderContainer.test();
    final history = container.read(searchHistoryProvider.notifier);
    history.record(
      const StudyTab(
        title: 'Genesis 2:7',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'genesis', chapter: 2, verse: 7),
      ),
    );
    final entries = container.read(searchHistoryProvider).entries;
    expect(entries.single.studyTab.title, 'Genesis 2');
    expect(entries.single.studyTab.location!.verse, 1);
    expect(entries.single.hits, 1);

    // The chapter-level twin merges into the same entry.
    history.record(
      const StudyTab(
        title: 'Genesis 2',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'genesis', chapter: 2),
      ),
    );
    expect(container.read(searchHistoryProvider).entries.single.hits, 2);
  });

  test('search suggestions rank with live history', () {
    final container = ProviderContainer.test();
    container
        .read(searchHistoryProvider.notifier)
        .record(
          const StudyTab(
            title: 'Genesis 2',
            kind: StudyTabKind.bible,
            resourceId: 'kjv',
            location: Location(bookId: 'genesis', chapter: 2),
          ),
        );
    final rows = container.read(searchSuggestionsProvider('gen'));
    expect(rows.first.label, 'Genesis 2');
    expect(rows.first.detail, '1 search');
  });
}
