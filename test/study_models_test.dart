import 'package:bowser/data/fixtures.dart';
import 'package:bowser/domain/models/study_library.dart';
import 'package:bowser/domain/models/study_space.dart';
import 'package:bowser/domain/models/study_tab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const bible = BibleTab(
    id: 'bible-tab',
    resourceId: 'kjv',
    isPinned: true,
    location: BibleLocation(
      bookId: 'john',
      chapter: 1,
      verse: 14,
      characterOffset: 12,
    ),
  );
  const commentary = CommentaryTab(
    id: 'commentary-tab',
    title: 'My commentary',
    resourceId: 'matthew-henry',
    location: CommentaryLocation(entryId: 'john-1-1-5', characterOffset: 24),
  );

  test('a space owns ordered tabs, pin state, and active tab identity', () {
    final space = StudySpace(
      id: 'space',
      name: 'Study',
      tabs: [commentary, bible],
      activeTabId: bible.id,
    );

    expect(space.tabs, [commentary, bible]);
    expect(space.pinnedTabs, [bible]);
    expect(space.openTabs, [commentary]);
    expect(space.activeTab, same(bible));
    expect(commentary.title, 'My commentary');
  });

  test('tabs carry typed restoration anchors without storing content', () {
    expect(bible.location.bookId, 'john');
    expect(bible.location.chapter, 1);
    expect(bible.location.verse, 14);
    expect(bible.location.characterOffset, 12);
    expect(commentary.location.entryId, 'john-1-1-5');
    expect(commentary.location.characterOffset, 24);
  });

  test('collection inputs are defensively copied and unmodifiable', () {
    final tabs = <StudyTab>[bible];
    final space = StudySpace(id: 'space', name: 'Study', tabs: tabs);
    tabs.clear();
    expect(space.tabs, [bible]);
    expect(() => space.tabs.clear(), throwsUnsupportedError);
  });

  test('base tabs expose resources and locations for every subtype', () {
    final tabs = <StudyTab>[bible, commentary];

    expect(tabs.map((tab) => tab.resourceId), ['kjv', 'matthew-henry']);
    expect(tabs.map((tab) => tab.location), [
      bible.location,
      commentary.location,
    ]);
    expect(tabs.map((tab) => tab.location.characterOffset), [12, 24]);
  });

  test('a space permits an empty or unselected state', () {
    final empty = StudySpace(id: 'empty', name: 'Empty', tabs: []);
    final unselected = StudySpace(id: 'space', name: 'Study', tabs: [bible]);
    expect(empty.activeTab, isNull);
    expect(unselected.activeTab, isNull);
  });

  test('a space rejects duplicate IDs and an unknown active tab', () {
    expect(
      () => StudySpace(id: 'space', name: 'Study', tabs: [bible, bible]),
      throwsArgumentError,
    );
    expect(
      () => StudySpace(
        id: 'space',
        name: 'Study',
        tabs: [bible],
        activeTabId: 'missing',
      ),
      throwsArgumentError,
    );
  });

  test('updates return modified immutable copies of the space', () {
    final copies = StudySpace(id: 'space', name: 'Study', tabs: []);
    final withBible = copies.addTab(bible);
    final selected = withBible.selectTab('bible-tab');
    final withBoth = selected.addTab(commentary);
    expect(withBoth.tabs, [bible, commentary]);
    expect(copies.tabs, isEmpty, reason: 'the original is not mutated');

    expect(
      withBoth.removeTab('bible-tab').activeTabId,
      'commentary-tab',
      reason: 'the nearest remaining tab becomes active',
    );
    expect(withBoth.removeTab('commentary-tab').activeTabId, 'bible-tab');
    expect(
      withBible.removeTab('bible-tab').activeTabId,
      isNull,
      reason: 'removing the only tab clears the active tab',
    );
    expect(
      withBible.activeTabId,
      isNull,
      reason: 'the original is not mutated',
    );
  });

  test('updates reject duplicates, unknown ids, and clear the active tab', () {
    final opened = StudySpace(
      id: 'space',
      name: 'Study',
      tabs: [commentary],
      activeTabId: commentary.id,
    );
    expect(() => opened.addTab(commentary), throwsArgumentError);
    expect(() => opened.removeTab('unknown'), throwsArgumentError);
    expect(() => opened.selectTab('unknown'), throwsArgumentError);
    expect(opened.selectTab(commentary.id), same(opened));
    expect(opened.selectTab(null).activeTabId, isNull);
  });

  test('the page store exposes resource metadata', () {
    expect(fixturePageStore.resource('kjv')?.name, 'King James Version');
    expect(
      fixturePageStore.resource('matthew-henry')?.blurb,
      'Commentary on John 1',
    );
    expect(fixturePageStore.resource('unknown'), isNull);
  });

  test('the library serves the session its spaces in switcher order', () {
    final StudyLibrary library = fixtureLibrary;
    expect(library.spaces().map((space) => space.id), [
      'gospel-of-john',
      'psalms-and-prayer',
      'beginnings',
    ]);
  });

  test('fixture resolution uses resource and location, not tab identity', () {
    expect(fixturePageFor(bible), same(pages['john']));
    expect(fixturePageFor(commentary), same(pages['commentary']));
    expect(
      fixturePageFor(
        const BibleTab(
          id: 'john',
          resourceId: 'unknown',
          location: BibleLocation(bookId: 'john', chapter: 1),
        ),
      ),
      isNull,
    );
  });

  test('the page store is the retrieval seam for the same resolution', () {
    expect(fixturePageStore.pageFor(commentary), same(pages['commentary']));
    expect(fixturePageStore.pageFor(bible), same(pages['john']));
    expect(
      fixturePageStore.pageFor(
        const BibleTab(
          id: 'john',
          resourceId: 'kjv',
          location: BibleLocation(bookId: 'john', chapter: 2),
        ),
      ),
      isNull,
      reason: 'an unresolvable reference yields null',
    );
  });
}
