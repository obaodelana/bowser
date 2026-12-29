import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/data/memory_study_library_store.dart';
import 'package:bowser/models/study_library.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/sidebar/passage_tab.dart';
import 'package:bowser/ui/sidebar/study_sidebar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _john = StudyTab(
  title: 'John 1 KJV',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'john', chapter: 1),
);
const _genesis = StudyTab(
  title: 'Genesis 1 KJV',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'gen', chapter: 1),
);
const _psalms = StudyTab(
  title: 'Psalms 23 KJV',
  kind: StudyTabKind.bible,
  resourceId: 'kjv',
  location: Location(bookId: 'ps', chapter: 23),
);

ProviderScope _scope(MemoryStudyLibraryStore store) => ProviderScope(
  overrides: [
    bibleDbForProvider.overrideWith(
      (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
    ),
    searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
    studyLibraryStoreProvider.overrideWithValue(store),
  ],
  child: const BowserApp(),
);

void _viewport(
  WidgetTester tester, {
  double width = 1440,
  double height = 900,
}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _sidebarTab(String title) => find.ancestor(
  of: find.descendant(
    of: find.byType(StudySidebar),
    matching: find.text(title),
  ),
  matching: find.byType(PassageTab),
);

List<String> _renderedTabTitles(WidgetTester tester) {
  final tabs = tester.widgetList<PassageTab>(find.byType(PassageTab)).toList();
  // Sort by vertical screen position so we verify visual order, not just tree order.
  final positioned = [
    for (final tab in tabs)
      (y: tester.getTopLeft(find.byWidget(tab)).dy, title: tab.title),
  ]..sort((a, b) => a.y.compareTo(b.y));
  return [for (final item in positioned) item.title];
}

void main() {
  testWidgets(
    'desktop sidebar drags tabs to reorder and persists the new order',
    (tester) async {
      _viewport(tester);
      final store = MemoryStudyLibraryStore();
      await tester.pumpWidget(_scope(store));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(StudySidebar)),
      );
      container.read(studySessionProvider.notifier)
        ..openTab(_john)
        ..openTab(_genesis)
        ..openTab(_psalms);
      await tester.pumpAndSettle();

      expect(_renderedTabTitles(tester), [
        'John 1 KJV',
        'Genesis 1 KJV',
        'Psalms 23 KJV',
      ]);
      expect(container.read(activeTabProvider)?.currentStudyTab, _psalms);

      // Drag the first tab down past the third tab.
      final johnCenter = tester.getCenter(_sidebarTab('John 1 KJV'));
      final psalmsBottom = tester.getBottomLeft(_sidebarTab('Psalms 23 KJV'));
      final gesture = await tester.startGesture(johnCenter);
      await tester.pump();
      await gesture.moveTo(Offset(johnCenter.dx, psalmsBottom.dy + 60));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(_renderedTabTitles(tester), [
        'Genesis 1 KJV',
        'Psalms 23 KJV',
        'John 1 KJV',
      ]);
      expect(
        container
            .read(activeSpaceProvider)
            .tabs
            .map((t) => t.currentStudyTab.title),
        ['Genesis 1 KJV', 'Psalms 23 KJV', 'John 1 KJV'],
      );
      // Reordering never changes the active tab.
      expect(container.read(activeTabProvider)?.currentStudyTab, _psalms);

      // The updated order was persisted.
      final saved = await store.load();
      expect(saved, isNotNull);
      final roundTripped = StudyLibrary.fromJson(saved!.toJson());
      expect(roundTripped.space.tabs.map((t) => t.currentStudyTab.title), [
        'Genesis 1 KJV',
        'Psalms 23 KJV',
        'John 1 KJV',
      ]);

      // Drag the last tab back to the top.
      final johnAfter = tester.getCenter(_sidebarTab('John 1 KJV'));
      final genesisTop = tester.getTopLeft(_sidebarTab('Genesis 1 KJV'));
      final dragUp = await tester.startGesture(johnAfter);
      await tester.pump();
      await dragUp.moveTo(Offset(johnAfter.dx, genesisTop.dy - 40));
      await tester.pump();
      await dragUp.up();
      await tester.pumpAndSettle();

      expect(_renderedTabTitles(tester), [
        'John 1 KJV',
        'Genesis 1 KJV',
        'Psalms 23 KJV',
      ]);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'mobile study panel long-press drags tabs without closing the sheet',
    (tester) async {
      _viewport(tester, width: 390, height: 844);
      final store = MemoryStudyLibraryStore();
      await tester.pumpWidget(_scope(store));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(StudySidebar)),
      );
      container.read(studySessionProvider.notifier)
        ..openTab(_john)
        ..openTab(_genesis)
        ..openTab(_psalms);
      await tester.pumpAndSettle();

      final johnCenter = tester.getCenter(_sidebarTab('John 1 KJV'));
      final psalmsBottom = tester.getBottomLeft(_sidebarTab('Psalms 23 KJV'));
      final gesture = await tester.startGesture(johnCenter);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.moveTo(Offset(johnCenter.dx, psalmsBottom.dy + 60));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Sheet stays open after reordering.
      expect(find.byType(ShadSheet), findsOneWidget);
      expect(_renderedTabTitles(tester), [
        'Genesis 1 KJV',
        'Psalms 23 KJV',
        'John 1 KJV',
      ]);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
