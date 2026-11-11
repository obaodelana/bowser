import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fixtures.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _genesisAnchor = StudyTab(
  title: 'Genesis 1',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'gen', chapter: 1),
);

/// The fake answers every translation id: these tests exercise the session
/// and page-store seams, not the database layer.
final _fakeDbOverride = bibleDbForProvider.overrideWith(
  (ref, resourceId) async => const FakeBibleDB(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('selection updates the active tab in the session', () async {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    addTearDown(container.dispose);
    container.read(studySessionProvider.notifier).selectTab('commentary');
    expect(container.read(activeSpaceProvider).activeTabId, 'commentary');
    expect(
      container.read(activeTabProvider)?.currentStudyTab.title,
      'Matthew Henry',
    );
    expect(
      await container.read(pageProvider.future),
      same(pages['commentary']),
    );

    container.read(studySessionProvider.notifier).selectTab(null);
    expect(container.read(activeTabProvider), isNull);
    expect(await container.read(pageProvider.future), isNull);
  });

  test('switching spaces preserves each space active tab in memory only', () {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    final session = container.read(studySessionProvider.notifier);
    session.selectTab('romans');
    session.selectSpace('psalms-and-prayer');
    expect(container.read(activeSpaceProvider).activeTabId, 'psalm');
    session.selectSpace('gospel-of-john');
    expect(container.read(activeSpaceProvider).activeTabId, 'romans');

    final fresh = ProviderContainer.test(overrides: [_fakeDbOverride]);
    expect(fresh.read(activeSpaceProvider).activeTabId, 'john');
  });

  test('reference links open into the current space only', () async {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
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
    expect((await container.read(pageProvider.future))?.title, 'Genesis 1');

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
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    expect(container.read(darkModeProvider), isFalse);
    container.read(darkModeProvider.notifier).toggle();
    expect(container.read(darkModeProvider), isTrue);
  });

  test('search history records at chapter granularity', () async {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    final history = container.read(searchHistoryProvider.notifier);
    await history.record(
      const StudyTab(
        title: 'Genesis 2:7',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2, verse: 7),
      ),
    );
    final entries = container.read(searchHistoryProvider).entries;
    expect(entries.single.studyTab.title, 'Genesis 2');
    expect(entries.single.studyTab.location!.verse, 1);
    expect(entries.single.hits, 1);

    // The chapter-level twin merges into the same entry.
    await history.record(
      const StudyTab(
        title: 'Genesis 2',
        kind: StudyTabKind.bible,
        resourceId: 'kjv',
        location: Location(bookId: 'gen', chapter: 2),
      ),
    );
    expect(container.read(searchHistoryProvider).entries.single.hits, 2);
  });

  test('search suggestions rank with live history', () async {
    final container = ProviderContainer.test(overrides: [_fakeDbOverride]);
    await container
        .read(searchHistoryProvider.notifier)
        .record(
          const StudyTab(
            title: 'Genesis 2',
            kind: StudyTabKind.bible,
            resourceId: 'kjv',
            location: Location(bookId: 'gen', chapter: 2),
          ),
        );
    final rows = await container.read(searchSuggestionsProvider('gen').future);
    expect(rows.first.label, 'Genesis 2');
    expect(rows.first.detail, '1 search');
  });
}
