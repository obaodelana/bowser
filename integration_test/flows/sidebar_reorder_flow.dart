import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/new_tab_view.dart';
import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:bowser/ui/sidebar/passage_tab.dart';
import 'package:bowser/ui/sidebar/study_sidebar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/e2e_harness.dart';

Finder _sidebarTab(String title) => find.ancestor(
  of: find.descendant(
    of: find.byType(StudySidebar),
    matching: find.text(title),
  ),
  matching: find.byType(PassageTab),
);

List<String> _renderedTabTitles(WidgetTester tester) {
  final tabs = tester.widgetList<PassageTab>(find.byType(PassageTab)).toList();
  final positioned = [
    for (final tab in tabs)
      (y: tester.getTopLeft(find.byWidget(tab)).dy, title: tab.title),
  ]..sort((a, b) => a.y.compareTo(b.y));
  return [for (final item in positioned) item.title];
}

Future<void> _ensureSidebarOpen(WidgetTester tester) async {
  if (find.byType(StudySidebar).evaluate().isEmpty) {
    await tester.tap(find.byTooltip('Open study panel'));
    await pumpUntilFound(tester, find.byType(StudySidebar));
  }
}

Future<void> _openPassageInNewTab(
  WidgetTester tester, {
  required String bookName,
  required int chapter,
  required bool newTestament,
  required String expectedTitle,
}) async {
  if (find.byType(NewTabView).evaluate().isEmpty) {
    await _ensureSidebarOpen(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(StudySidebar),
        matching: find.text('New tab'),
      ),
    );
    await pumpUntilFound(tester, find.byType(NewTabView));
  }
  await openReferenceSelector(tester);
  await pickChapterInSelector(
    tester,
    bookName: bookName,
    chapter: chapter,
    newTestament: newTestament,
  );
  await pumpUntilFound(
    tester,
    find.descendant(
      of: find.byType(ChapterHeader),
      matching: find.text(expectedTitle),
    ),
  );
}

Future<void> _dragTab(
  WidgetTester tester, {
  required Offset from,
  required Offset to,
}) async {
  final platform = Theme.of(tester.element(find.byType(StudySidebar))).platform;
  final delayed =
      platform == TargetPlatform.iOS ||
      platform == TargetPlatform.android ||
      platform == TargetPlatform.fuchsia;

  final gesture = await tester.startGesture(from);
  if (delayed) {
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
  } else {
    await tester.pump(const Duration(milliseconds: 50));
  }

  const steps = 6;
  for (var i = 1; i <= steps; i++) {
    final next = Offset.lerp(from, to, i / steps)!;
    await gesture.moveTo(next);
    await tester.pump(const Duration(milliseconds: 40));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

void registerSidebarReorderFlows(E2ETestRegistrar testE2E) {
  group('sidebar reorder', () {
    testE2E('dragging tabs in the sidebar reorders them and keeps active tab', (
      tester,
    ) async {
      await pumpFreshApp(tester);

      await _openPassageInNewTab(
        tester,
        bookName: 'Genesis',
        chapter: 1,
        newTestament: false,
        expectedTitle: 'Genesis 1 BAB',
      );
      await _openPassageInNewTab(
        tester,
        bookName: 'Psalms',
        chapter: 23,
        newTestament: false,
        expectedTitle: 'Psalms 23 BAB',
      );
      await _openPassageInNewTab(
        tester,
        bookName: 'John',
        chapter: 3,
        newTestament: true,
        expectedTitle: 'John 3 BAB',
      );

      await _ensureSidebarOpen(tester);
      await pumpUntilFound(tester, _sidebarTab('Genesis 1 BAB'));

      expect(_renderedTabTitles(tester), [
        'Genesis 1 BAB',
        'Psalms 23 BAB',
        'John 3 BAB',
      ]);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(StudySidebar)),
      );
      expect(
        container.read(activeTabProvider)?.currentStudyTab.title,
        'John 3 BAB',
      );

      // Drag the first tab down past the last tab.
      final genesisCenter = tester.getCenter(_sidebarTab('Genesis 1 BAB'));
      final johnBottom = tester.getBottomLeft(_sidebarTab('John 3 BAB'));
      await _dragTab(
        tester,
        from: genesisCenter,
        to: Offset(genesisCenter.dx, johnBottom.dy + 60),
      );

      expect(find.byType(StudySidebar), findsOneWidget);
      expect(_renderedTabTitles(tester), [
        'Psalms 23 BAB',
        'John 3 BAB',
        'Genesis 1 BAB',
      ]);
      expect(
        container
            .read(activeSpaceProvider)
            .tabs
            .map((t) => t.currentStudyTab.title),
        ['Psalms 23 BAB', 'John 3 BAB', 'Genesis 1 BAB'],
      );
      expect(
        container.read(activeTabProvider)?.currentStudyTab.title,
        'John 3 BAB',
      );

      // Drag the last tab back to the top.
      final genesisAfter = tester.getCenter(_sidebarTab('Genesis 1 BAB'));
      final psalmsTop = tester.getTopLeft(_sidebarTab('Psalms 23 BAB'));
      await _dragTab(
        tester,
        from: genesisAfter,
        to: Offset(genesisAfter.dx, psalmsTop.dy - 40),
      );

      expect(_renderedTabTitles(tester), [
        'Genesis 1 BAB',
        'Psalms 23 BAB',
        'John 3 BAB',
      ]);
      expect(
        container.read(activeTabProvider)?.currentStudyTab.title,
        'John 3 BAB',
      );
      expect(tester.takeException(), isNull);
    });
  });
}
