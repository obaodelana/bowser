import 'package:bowser/data/bible_page_store.dart';
import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fixtures.dart';
import 'package:bowser/models/search_history.dart';
import 'package:bowser/models/space_history.dart';
import 'package:bowser/models/study_library.dart';
import 'package:bowser/models/study_space.dart';
import 'package:bowser/models/tab.dart';
import 'package:flutter_test/flutter_test.dart';

const johnTab = StudyTab(
  title: 'John 1',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'john', chapter: 1, verse: 14),
);
const commentaryTab = StudyTab(
  title: 'Matthew Henry',
  kind: StudyTabKind.commentary,
  resourceId: 'matthew-henry',
  location: Location(bookId: 'john', chapter: 1),
);
const romansTab = StudyTab(
  title: 'Romans 8',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'romans', chapter: 8),
);
const notesTab = StudyTab(
  title: 'Notes',
  kind: StudyTabKind.notes,
  resourceId: 'me/notes',
);

Tab tabOf(String uuid, StudyTab studyTab) =>
    Tab(uuid: uuid, history: [studyTab]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('anchors carry a title, kind, resource, and location', () {
    expect(commentaryTab.title, 'Matthew Henry');
    expect(commentaryTab.kind, StudyTabKind.commentary);
    expect(johnTab.location?.bookId, 'john');
    expect(johnTab.location?.chapter, 1);
    expect(johnTab.location?.verse, 14);
    expect(notesTab.location, isNull, reason: 'notes have no scripture anchor');
  });

  test('anchors validate their kind against the location', () {
    expect(
      () => StudyTab(
        title: 'Broken',
        kind: StudyTabKind.commentary,
        resourceId: 'r',
      ),
      throwsA(isA<AssertionError>()),
      reason: 'only notes are locationless',
    );
    expect(
      () => StudyTab(
        title: 'Broken',
        kind: StudyTabKind.notes,
        resourceId: 'r',
        location: Location(bookId: 'a', chapter: 1),
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  test('anchors and locations are value objects', () {
    final sameJohn = StudyTab(
      title: 'John 1',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'john', chapter: 1, verse: 14),
    );
    expect(johnTab, sameJohn);
    expect(johnTab.hashCode, sameJohn.hashCode);
    expect(commentaryTab, isNot(johnTab));
  });

  test('a tab shows current and first anchors and validates the index', () {
    final tab = Tab(
      uuid: 'tab',
      history: [johnTab, commentaryTab],
      historyIndex: 1,
    );
    expect(tab.currentStudyTab, commentaryTab);
    expect(tab.firstStudyTab, johnTab, reason: 'the bottom of the stack');
    expect(tab.canBack, isTrue);
    expect(tab.canForward, isFalse);

    expect(
      () => Tab(uuid: 'tab', history: []),
      throwsArgumentError,
      reason: 'a tab needs at least one study tab',
    );
    expect(
      () => Tab(uuid: 'tab', history: [johnTab], historyIndex: 1),
      throwsArgumentError,
      reason: 'the index must identify a study tab',
    );
  });

  test(
    'push appends in place, truncates forward anchors, and caps the stack',
    () {
      final opened = tabOf('tab', johnTab);
      opened.push(commentaryTab);
      expect(opened.history, [johnTab, commentaryTab]);
      expect(opened.historyIndex, 1);

      opened.back();
      expect(opened.currentStudyTab, johnTab);

      opened.push(romansTab);
      expect(opened.history, [
        johnTab,
        romansTab,
      ], reason: 'push truncates the anchors saved after the current position');

      final deep = tabOf('tab', johnTab);
      for (var i = 0; i < studyHistoryLimit + 2; i++) {
        deep.push(
          StudyTab(
            title: 'Dream $i',
            kind: StudyTabKind.notes,
            resourceId: 'me/notes-$i',
          ),
        );
      }
      expect(
        deep.history.length,
        studyHistoryLimit,
        reason: 'the history never exceeds the limit',
      );
      expect(deep.history.first, isNot(johnTab), reason: 'the oldest fell off');
      expect(deep.currentStudyTab.title, 'Dream ${studyHistoryLimit + 1}');
    },
  );

  test('back and forward walk the stack without losing anchors', () {
    final tab = tabOf('tab', johnTab)
      ..push(commentaryTab)
      ..push(romansTab);
    tab
      ..back()
      ..back();
    expect(tab.currentStudyTab, johnTab);
    expect(tab.history.length, 3);
    expect(tab.canBack, isFalse);

    expect(() => tab.back(), throwsStateError);
    tab
      ..forward()
      ..forward();
    expect(tab.currentStudyTab, romansTab);
    expect(
      () => tab.forward(),
      throwsStateError,
      reason: 'the top of the stack is reached',
    );
    expect(tab.history.length, 3, reason: 'walking never removes anchors');
  });

  test('a space owns ordered tabs and active tab identity', () {
    final space = StudySpace(
      uuid: 'space',
      name: 'Study',
      tabs: [tabOf('bible', johnTab), tabOf('writing', notesTab)],
      activeTabId: 'bible',
    );

    expect(space.uuid, 'space');
    expect(space.name, 'Study');
    expect(space.tabs.map((tab) => tab.uuid), ['bible', 'writing']);
    expect(space.activeTab?.currentStudyTab, johnTab);
  });

  test('a space mutates its tabs in place', () {
    final space = StudySpace(
      uuid: 'space',
      name: 'Study',
      tabs: [tabOf('bible', johnTab)],
    );
    final sameBible = space.tabs.single;

    space
      ..addTab(tabOf('writing', romansTab))
      ..selectTab('bible');
    expect(space.activeTabId, 'bible');
    expect(space.tabs.map((tab) => tab.uuid), ['bible', 'writing']);
    expect(
      identical(space.tabs.first, sameBible),
      isTrue,
      reason: 'existing tabs are not rebuilt on mutation',
    );

    space.removeTab('writing');
    expect(space.activeTabId, 'bible', reason: 'removing keeps the active one');
    expect(space.tabs.map((tab) => tab.uuid), ['bible']);

    space.removeTab('bible');
    expect(space.activeTabId, isNull, reason: 'no tab remains to activate');

    // Closing the active tab focuses its left neighbor.
    final three = StudySpace(
      uuid: 'space',
      name: 'Study',
      tabs: [tabOf('a', johnTab), tabOf('b', romansTab), tabOf('c', notesTab)],
      activeTabId: 'b',
    )..removeTab('b');
    expect(three.activeTabId, 'a', reason: 'the left neighbor takes over');

    // Closing the leftmost active tab falls forward to the next remaining.
    final leftmost = StudySpace(
      uuid: 'space',
      name: 'Study',
      tabs: [tabOf('a', johnTab), tabOf('b', romansTab)],
      activeTabId: 'a',
    )..removeTab('a');
    expect(leftmost.activeTabId, 'b', reason: 'nothing to the left — go right');
  });

  test('a space reorders its tabs in place without changing activeTabId', () {
    final first = tabOf('a', johnTab);
    final second = tabOf('b', romansTab);
    final third = tabOf('c', notesTab);
    final space = StudySpace(
      uuid: 'space',
      name: 'Study',
      tabs: [first, second, third],
      activeTabId: 'b',
    );

    space.reorderTab(0, 2);
    expect(space.tabs.map((tab) => tab.uuid), ['b', 'c', 'a']);
    expect(space.activeTabId, 'b');
    expect(identical(space.tabs[2], first), isTrue);

    // Moving the active tab itself preserves activeTabId.
    space.reorderTab(0, 1);
    expect(space.tabs.map((tab) => tab.uuid), ['c', 'b', 'a']);
    expect(space.activeTabId, 'b');

    // Moving backward works too.
    space.reorderTab(2, 0);
    expect(space.tabs.map((tab) => tab.uuid), ['a', 'c', 'b']);
    expect(space.activeTabId, 'b');

    // Same-index move is a no-op.
    space.reorderTab(1, 1);
    expect(space.tabs.map((tab) => tab.uuid), ['a', 'c', 'b']);

    // Out-of-range indices throw.
    expect(() => space.reorderTab(-1, 0), throwsRangeError);
    expect(() => space.reorderTab(0, 3), throwsRangeError);
    expect(() => space.reorderTab(3, 0), throwsRangeError);
    expect(() => space.reorderTab(0, -1), throwsRangeError);

    final empty = StudySpace(uuid: 'empty', name: 'Empty', tabs: []);
    expect(() => empty.reorderTab(0, 0), throwsRangeError);
  });

  test('a space rejects duplicates, unknown ids, and duplicate adds', () {
    final space = StudySpace(
      uuid: 'space',
      name: 'Study',
      tabs: [tabOf('bible', johnTab)],
    );
    expect(() => space.addTab(tabOf('bible', romansTab)), throwsArgumentError);
    expect(() => space.removeTab('unknown'), throwsArgumentError);
    expect(() => space.selectTab('unknown'), throwsArgumentError);
    expect(
      () => StudySpace(
        uuid: 'space',
        name: 'Study',
        tabs: [tabOf('bible', johnTab), tabOf('bible', romansTab)],
      ),
      throwsArgumentError,
    );
    expect(
      () => StudySpace(
        uuid: 'space',
        name: 'Study',
        tabs: [tabOf('bible', johnTab)],
        activeTabId: 'missing',
      ),
      throwsArgumentError,
    );
  });

  test('a library rewrites its last selected space in place', () {
    final spaces = [
      StudySpace(uuid: 'a', name: 'A', tabs: [tabOf('t', johnTab)]),
      StudySpace(uuid: 'b', name: 'B', tabs: [tabOf('t', romansTab)]),
    ];
    final library = StudyLibrary(spaces: spaces, activeSpaceId: 'b');
    expect(library.space.uuid, 'b', reason: 'the last selected space is shown');

    library.selectSpace('a');
    expect(library.space.name, 'A');

    expect(
      () => library.selectSpace('missing'),
      throwsArgumentError,
      reason: 'the space selection must name a known space',
    );
    expect(
      () => StudyLibrary(spaces: spaces, activeSpaceId: 'missing'),
      throwsArgumentError,
      reason: 'the active space must belong to the library',
    );
  });

  test('every session starts from a single empty default space', () {
    final library = buildDefaultLibrary();
    expect(library.spaces, hasLength(1));
    expect(library.space.uuid, 'default');
    expect(library.space.name, 'Default');
    expect(library.space.tabs, isEmpty);
    expect(library.space.activeTabId, isNull);
    expect(library.activeSpaceId, 'default');
  });

  test(
    'page resolution uses resource and location, not tab identity',
    () async {
      final store = BiblePageStore(
        dbFor: (resourceId) async =>
            resourceId == 'kjv' ? const FakeBibleDB() : null,
      );
      final johnPage = await store.pageFor(johnTab);
      expect(johnPage?.title, 'John 1');
      expect(
        johnPage?.subtitle,
        'Gospel',
        reason: 'the book category subtitles the page',
      );
      // Attribution comes from the translation's own metadata.
      expect(johnPage?.sourceTitle, 'King James Version');
      expect(johnPage?.sourceLicense, 'Public domain');
      expect(await store.pageFor(commentaryTab), same(pages['commentary']));
      final placeholder = await store.pageFor(
        const StudyTab(
          title: 'John 2',
          kind: StudyTabKind.bible,
          resourceId: 'kjv',
          location: Location(bookId: 'john', chapter: 2),
        ),
      );
      expect(
        placeholder?.title,
        'John 2',
        reason: 'known chapters placeholder',
      );
      expect(
        await store.pageFor(
          const StudyTab(
            title: 'Narnia 1',
            kind: StudyTabKind.bible,
            resourceId: 'kjv',
            location: Location(bookId: 'narnia', chapter: 1),
          ),
        ),
        isNull,
        reason: 'an unknown book yields null',
      );
      expect(
        await store.pageFor(
          const StudyTab(
            title: 'John 1 elsewhere',
            kind: StudyTabKind.bible,
            resourceId: 'unknown',
            location: Location(bookId: 'john', chapter: 1),
          ),
        ),
        isNull,
        reason: 'resources the translation registry does not serve yield null',
      );
    },
  );

  test('search history ranks recency and counts hits', () {
    final first = DateTime(2026, 1, 1, 9);
    final second = DateTime(2026, 1, 2, 9);
    var history = SearchHistory()
        .record(johnTab, first)
        .record(commentaryTab, second);

    expect(history.entries.first.studyTab, commentaryTab);
    expect(history.entries.first.hits, 1);

    history = history.record(johnTab, DateTime(2026, 1, 3, 9));
    expect(history.entries.first.studyTab, johnTab);
    expect(history.entries.first.hits, 2);
    expect(history.entries.map((entry) => entry.studyTab), [
      johnTab,
      commentaryTab,
    ]);
  });

  test('a space renames itself, but never to nothing', () {
    final space = StudySpace(uuid: 'space', name: 'Study', tabs: []);
    space.rename('  Plain name  ');
    expect(space.name, 'Plain name', reason: 'the name is trimmed');

    expect(() => space.rename('   '), throwsArgumentError);
    expect(
      () => space.rename('x' * (studySpaceNameLimit + 1)),
      throwsArgumentError,
    );
    expect(
      space.name,
      'Plain name',
      reason: 'a refused rename changes nothing',
    );
  });

  test('a library adds and removes spaces', () {
    final library = StudyLibrary(
      spaces: [StudySpace(uuid: 'a', name: 'A', tabs: [])],
      activeSpaceId: 'a',
    );

    library.addSpace(StudySpace(uuid: 'b', name: 'B', tabs: []));
    expect(library.spaces.map((space) => space.uuid), ['a', 'b']);
    expect(library.activeSpaceId, 'a', reason: 'adding does not switch');

    expect(
      () => library.addSpace(StudySpace(uuid: 'b', name: 'B', tabs: [])),
      throwsArgumentError,
      reason: 'a space id is unique in the library',
    );

    // Removing the active space hands the view to its right neighbor.
    library.selectSpace('b');
    library.removeSpace('b');
    expect(library.spaces.map((space) => space.uuid), ['a']);
    expect(library.activeSpaceId, 'a');

    expect(
      () => library.removeSpace('missing'),
      throwsArgumentError,
      reason: 'an unknown space cannot be removed',
    );
    expect(
      () => library.removeSpace('a'),
      throwsArgumentError,
      reason: 'the library keeps at least one space',
    );
  });

  test('a space history records visits, most recent first', () {
    final first = DateTime(2026, 1, 1, 9);
    final second = DateTime(2026, 1, 2, 9);
    var history = SpaceHistory()
        .record(johnTab, first)
        .record(commentaryTab, second);

    expect(history.entries.first.studyTab, commentaryTab);
    expect(history.entries.first.lastVisited, second);
    expect(history.entries.first.visits, 1);

    // A repeat visit moves the anchor to the front and counts it.
    history = history.record(johnTab, DateTime(2026, 1, 3, 9));
    expect(history.entries.map((entry) => entry.studyTab), [
      johnTab,
      commentaryTab,
    ]);
    expect(history.entries.first.visits, 2);

    expect(
      () => SpaceHistory(
        entries: [
          SpaceHistoryEntry(studyTab: johnTab, lastVisited: first),
          SpaceHistoryEntry(studyTab: johnTab, lastVisited: second),
        ],
      ),
      throwsArgumentError,
      reason: 'an anchor appears once',
    );
  });

  test('a space history keeps only the most recent visits', () {
    var history = SpaceHistory();
    for (var i = 0; i < spaceHistoryLimit + 10; i++) {
      history = history.record(
        StudyTab(
          title: 'Dream $i',
          kind: StudyTabKind.notes,
          resourceId: 'me/notes-$i',
        ),
        DateTime(2026, 1, 1, 9),
      );
    }
    expect(history.entries, hasLength(spaceHistoryLimit));
    expect(
      history.entries.first.studyTab.title,
      'Dream ${spaceHistoryLimit + 9}',
    );
  });
}
