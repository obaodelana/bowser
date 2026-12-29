import 'dart:ui' show PointerDeviceKind;

import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/models/bible_db.dart';
import 'package:bowser/models/book_divisions.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/new_tab_view.dart';
import 'package:bowser/ui/reference_selector/desktop_reference_selector.dart';
import 'package:bowser/ui/reference_selector/mobile_reference_selector.dart';
import 'package:bowser/ui/reference_selector/reference_selector.dart';
import 'package:bowser/ui/toolbar/browser_bar.dart';
import 'package:bowser/ui/widgets/icons/book_icon.dart';
import 'package:bowser/ui/widgets/suggestion_list.dart';
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderScope _scope() => ProviderScope(
  overrides: [
    bibleDbForProvider.overrideWith(
      (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
    ),
    searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
  ],
  child: const BowserApp(),
);

void _viewport(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('book_divisions', () {
    test(
      'splits prophets into major & minor and epistles into pauline & general',
      () {
        const books = [
          Book(id: 'gen', name: 'Genesis', abbreviations: []),
          Book(id: 'isa', name: 'Isaiah', abbreviations: []),
          Book(id: 'hos', name: 'Hosea', abbreviations: []),
          Book(id: 'john', name: 'John', abbreviations: []),
          Book(id: 'acts', name: 'Acts', abbreviations: []),
          Book(id: 'rom', name: 'Romans', abbreviations: []),
          Book(id: 'heb', name: 'Hebrews', abbreviations: []),
          Book(id: 'rev', name: 'Revelation', abbreviations: []),
        ];
        final grouped = groupBooksByDivision(books);

        expect(
          grouped.oldTestament.map((g) => g.division),
          equals([
            BookDivision.law,
            BookDivision.majorProphets,
            BookDivision.minorProphets,
          ]),
        );
        expect(
          grouped.newTestament.map((g) => g.division),
          equals([
            BookDivision.gospelsAndActs,
            BookDivision.paulineEpistles,
            BookDivision.generalEpistles,
            BookDivision.apocalyptic,
          ]),
        );
        expect(bookHeroGenreLabel('john'), equals('Gospel'));
        expect(bookHeroGenreLabel('acts'), equals('History'));
        expect(bookHeroGenreLabel('isa'), equals('Major Prophet'));
        expect(bookHeroGenreLabel('hos'), equals('Minor Prophet'));
        expect(bookHeroGenreLabel('rom'), equals('Pauline Epistle'));
        expect(bookHeroGenreLabel('heb'), equals('General Epistle'));
        expect(
          bookCategorySubtitle(
            const Book(id: 'john', name: 'John', abbreviations: []),
          ),
          equals('Gospel'),
        );
        expect(
          bookCategorySubtitle(
            const Book(id: 'custom', name: 'Custom Book', abbreviations: []),
          ),
          equals('Custom Book'),
        );
      },
    );
  });

  group('topPassagesInActiveSpaceProvider', () {
    test('ranks most-visited chapters in the active space up to 3', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const ps23 = StudyTab(
        title: 'Psalms 23 BAB',
        kind: StudyTabKind.bible,
        resourceId: 'bab',
        location: Location(bookId: 'ps', chapter: 23),
      );
      const john1 = StudyTab(
        title: 'John 1 BAB',
        kind: StudyTabKind.bible,
        resourceId: 'bab',
        location: Location(bookId: 'john', chapter: 1),
      );
      const rom8 = StudyTab(
        title: 'Romans 8 BAB',
        kind: StudyTabKind.bible,
        resourceId: 'bab',
        location: Location(bookId: 'rom', chapter: 8),
      );
      const gen1 = StudyTab(
        title: 'Genesis 1 BAB',
        kind: StudyTabKind.bible,
        resourceId: 'bab',
        location: Location(bookId: 'gen', chapter: 1),
      );

      final records = container.read(spaceRecordsProvider.notifier);
      records.recordVisit(gen1);
      records.recordVisit(rom8);
      records.recordVisit(rom8);
      records.recordVisit(john1);
      records.recordVisit(john1);
      records.recordVisit(john1);
      records.recordVisit(ps23);
      records.recordVisit(ps23);
      records.recordVisit(ps23);
      records.recordVisit(ps23);

      final top = container.read(topPassagesInActiveSpaceProvider);
      expect(
        top.map((a) => '${a.location!.bookId}:${a.location!.chapter}'),
        equals(['ps:23', 'john:1', 'rom:8']),
      );
    });
  });

  group('Full-screen ReferenceSelector', () {
    testWidgets(
      'desktop shows split divisions, book icons, Top in Default, and Shift-click verse step',
      (tester) async {
        _viewport(tester, 1440, 900);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        // Navigate to John 1 and Psalms 23 so "Top in Default" populates.
        final searchField = find.byKey(
          const ValueKey('browser-search-field-input'),
        );
        await tester.enterText(searchField, 'psalm 23');
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        await tester.enterText(searchField, 'john 1');
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Open the full-screen reference selector from the unified ReferenceChip.
        await tester.tap(find.byType(ReferenceChip));
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);
        expect(find.byType(BrowserBar), findsOneWidget);

        // Canonical division headings including split Prophets & Epistles.
        expect(find.text('Old Testament'), findsOneWidget);
        expect(find.text('New Testament'), findsOneWidget);
        expect(find.text('Law'), findsOneWidget);
        expect(find.text('Major Prophets'), findsOneWidget);
        expect(find.text('Minor Prophets'), findsOneWidget);
        expect(find.text('Gospels & Acts'), findsOneWidget);
        expect(find.text('Pauline Epistles'), findsOneWidget);
        expect(find.text('General Epistles'), findsOneWidget);
        expect(find.text('Apocalyptic'), findsOneWidget);
        expect(find.text('Top in Default'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ReferenceSelector),
            matching: find.byType(BookIcon),
          ),
          findsWidgets,
        );
        // No standalone "Pick a specific verse" button on desktop.
        expect(find.textContaining('Pick a specific verse'), findsNothing);

        // Shift-click chapter 1 of John to enter the verse matrix.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('1'),
              )
              .first,
        );
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();

        expect(find.text('John chapters'), findsOneWidget);
        expect(find.text('Open chapter'), findsOneWidget);
        expect(find.text('Open John 1:1'), findsOneWidget);

        // Pick verse 3 and open it.
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('3'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Open John 1:3'), findsOneWidget);
        expect(find.textContaining('All things were made'), findsWidgets);

        await tester.tap(find.text('Open John 1:3'));
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Escape closes the desktop reference selector', (tester) async {
      _viewport(tester, 1440, 900);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ReferenceChip));
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsNothing);
    });

    testWidgets(
      'mobile Pick verse toggle drills into verse grid with live preview',
      (tester) async {
        _viewport(tester, 390, 844);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(MobileBrowserBar),
            matching: find.byType(ReferenceChip),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);
        expect(find.byType(MobileBrowserBar), findsOneWidget);

        // Switch to New Testament, tap John.
        await tester.tap(find.text('New Testament'));
        await tester.pumpAndSettle();
        expect(find.text('Gospels & Acts'), findsOneWidget);
        expect(find.text('Pauline Epistles'), findsOneWidget);
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('John'),
              )
              .first,
        );
        await tester.pumpAndSettle();

        // Turn on Pick verse and tap chapter 1.
        await tester.tap(find.text('Pick verse'));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('1'),
              )
              .first,
        );
        await tester.pumpAndSettle();

        // Select verse 3 and confirm.
        expect(find.text('Open John 1:1'), findsOneWidget);
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('3'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Open John 1:3'), findsOneWidget);
        expect(find.textContaining('All things were made'), findsWidgets);

        await tester.tap(find.text('Open John 1:3'));
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('smaller screen book tiles highlight on hover', (tester) async {
      _viewport(tester, 390, 844);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(MobileBrowserBar),
          matching: find.byType(ReferenceChip),
        ),
      );
      await tester.pumpAndSettle();

      final exodusText = find
          .descendant(
            of: find.byType(ReferenceSelector),
            matching: find.text('Exodus'),
          )
          .first;
      final exodusContainer = find
          .ancestor(of: exodusText, matching: find.byType(Container))
          .first;
      final idleDecoration =
          tester.widget<Container>(exodusContainer).decoration!
              as BoxDecoration;

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(exodusText));
      await tester.pumpAndSettle();

      final hoverDecoration =
          tester.widget<Container>(exodusContainer).decoration!
              as BoxDecoration;
      expect(hoverDecoration.color, isNot(equals(idleDecoration.color)));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Cmd/Ctrl+K toggles the reference selector on new-tab page and Bible tabs',
      (tester) async {
        _viewport(tester, 1440, 900);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        // New-tab state: Cmd+K opens and toggles closed; Ctrl+K opens and closes.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        // Open a Bible tab via search.
        final searchField = find.byKey(
          const ValueKey('browser-search-field-input'),
        );
        await tester.enterText(searchField, 'john 1');
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Cmd+K opens the reference selector; pressing it again closes it.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        // Ctrl+K also opens the reference selector.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);

        // Close it, then confirm Alt+Ctrl+K falls through.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        // Non-Bible (note) tab: Cmd+K does not open the selector.
        final container = ProviderScope.containerOf(
          tester.element(find.byType(BowserApp)),
        );
        container
            .read(studySessionProvider.notifier)
            .openTab(
              const StudyTab(
                title: 'Study Notes',
                kind: StudyTabKind.notes,
                resourceId: 'note-1',
              ),
            );
        await tester.pumpAndSettle();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'switching translations closes the open reference selector immediately',
      (tester) async {
        _viewport(tester, 390, 844);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(MobileBrowserBar),
            matching: find.byType(ReferenceChip),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsOneWidget);

        // Open the inline TranslationControl and pick KJV.
        await tester.tap(find.byType(TranslationControl));
        await tester.pumpAndSettle();
        await tester.tap(find.text('KJV').last);
        await tester.pumpAndSettle();

        expect(find.byType(ReferenceSelector), findsNothing);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(BowserApp)),
        );
        expect(container.read(activeTranslationIdProvider), equals('kjv'));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'desktop selector switches to OT/NT mobile tabs before falling back to a single column',
      (tester) async {
        // 1100px wide with 240px sidebar -> 860px main pane (< 960px):
        // must use OT/NT tabs rather than stacking testaments vertically,
        // while keeping TranslationControl in BrowserBar (> 700px).
        _viewport(tester, 1100, 820);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(BrowserBar),
            matching: find.byType(TranslationControl),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byType(ReferenceChip));
        await tester.pumpAndSettle();

        expect(find.byType(MobileReferenceSelector), findsOneWidget);
        expect(find.byType(DesktopReferenceSelector), findsNothing);
        expect(find.text('Old Testament'), findsOneWidget);
        expect(find.text('New Testament'), findsOneWidget);
        // Inline translation selector is omitted since BrowserBar shows it.
        expect(
          find.descendant(
            of: find.byType(ReferenceSelector),
            matching: find.byType(TranslationControl),
          ),
          findsNothing,
        );

        // Resize to 1280px (1040px main pane >= 960px): switches to side-by-
        // side DesktopReferenceSelector.
        tester.view.physicalSize = const Size(1280, 820);
        await tester.pumpAndSettle();
        expect(find.byType(DesktopReferenceSelector), findsOneWidget);
        expect(find.byType(MobileReferenceSelector), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mobile places OT/NT + translation + close row just above bottom bar and X closes selector',
      (tester) async {
        _viewport(tester, 390, 844);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(MobileBrowserBar),
            matching: find.byType(ReferenceChip),
          ),
        );
        await tester.pumpAndSettle();

        final controlsBar = find.byKey(
          const ValueKey('mobile-selector-controls-bar'),
        );
        expect(controlsBar, findsOneWidget);

        // Controls row sits below the book grid and directly above MobileBrowserBar.
        final genesisRect = tester.getRect(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('Genesis'),
              )
              .first,
        );
        final controlsRect = tester.getRect(controlsBar);
        final bottomBarRect = tester.getRect(find.byType(MobileBrowserBar));
        expect(controlsRect.top, greaterThan(genesisRect.bottom));
        expect(controlsRect.bottom, closeTo(bottomBarRect.top, 2));

        // Both TranslationControl and Close (X) live in that row.
        expect(
          find.descendant(
            of: controlsBar,
            matching: find.byType(TranslationControl),
          ),
          findsOneWidget,
        );
        final closeButton = find.descendant(
          of: controlsBar,
          matching: find.byTooltip('Close reference selector'),
        );
        expect(closeButton, findsOneWidget);

        await tester.tap(closeButton);
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        // On desktop, the X button also closes the selector.
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ReferenceChip));
        await tester.pumpAndSettle();
        expect(find.byType(DesktopReferenceSelector), findsOneWidget);
        await tester.tap(find.byTooltip('Close reference selector'));
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'desktop reference selector opens appear in Continue reading without subtitle and stay out of recent searches',
      (tester) async {
        _viewport(tester, 1440, 900);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        // Open Psalms 23 from the desktop reference selector.
        await tester.tap(find.byType(ReferenceChip));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('Psalms'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('23'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        // Return to New Tab: Psalms 23 shows in "Continue reading" with no subtitle.
        await tester.tap(find.text('New tab'));
        await tester.pumpAndSettle();
        expect(find.text('Continue reading'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(NewTabView),
            matching: find.text('Psalms 23'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(NewTabView),
            matching: find.textContaining('search'),
          ),
          findsNothing,
        );

        // Open the omnibox dropdown (Cmd+L): empty-query recent searches must
        // NOT include Psalms 23.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
        expect(find.byType(SuggestionList), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SuggestionList),
            matching: find.text('Psalms 23'),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'mobile reference selector opens appear in Continue reading without subtitle and stay out of recent searches',
      (tester) async {
        _viewport(tester, 390, 844);
        await tester.pumpWidget(_scope());
        await tester.pumpAndSettle();

        // Open John 1 from the mobile reference selector.
        await tester.tap(
          find.descendant(
            of: find.byType(MobileBrowserBar),
            matching: find.byType(ReferenceChip),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('New Testament'));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('John'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(ReferenceSelector),
                matching: find.text('1'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReferenceSelector), findsNothing);

        // Open study panel sheet and switch to New Tab.
        await tester.tap(find.byTooltip('Open study panel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('New tab'));
        await tester.pumpAndSettle();

        expect(find.text('Continue reading'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(NewTabView),
            matching: find.text('John 1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(NewTabView),
            matching: find.textContaining('search'),
          ),
          findsNothing,
        );

        // Focus the omnibox: empty-query recent searches must NOT include John 1.
        await tester.tap(
          find.byKey(const ValueKey('browser-search-field-input')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SuggestionList), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SuggestionList),
            matching: find.text('John 1'),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
