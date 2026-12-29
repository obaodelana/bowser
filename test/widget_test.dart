import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/models/bible_db.dart';
import 'package:bowser/models/page_store.dart';
import 'package:bowser/models/passage.dart';
import 'package:bowser/models/study_library.dart';
import 'package:bowser/models/study_space.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/models/tab_page.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/config/layout.dart';
import 'package:bowser/ui/config/theme.dart';
import 'package:bowser/ui/new_tab_view.dart';
import 'package:bowser/ui/panel/right_panel.dart';
import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:bowser/ui/reading_view.dart';
import 'package:bowser/ui/reference_selector/reference_selector.dart';
import 'package:bowser/ui/sidebar/passage_tab.dart';
import 'package:bowser/ui/sidebar/study_sidebar.dart';
import 'package:bowser/ui/toolbar/browser_bar.dart';
import 'package:bowser/ui/widgets/favourites_section.dart';
import 'package:bowser/ui/widgets/icons/asset_icon.dart';
import 'package:bowser/ui/widgets/icons/study_space_icon.dart';
import 'package:bowser/ui/widgets/shortcut_hint.dart';
import 'package:bowser/ui/widgets/suggestion_list.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// The fake database answers every translation id, so widget tests exercise
/// the UI against the same mock catalog the preview shipped with — no
/// database files, no platform channels. The fake search index serves the
/// same fixture chapters as keyword hits.
ProviderScope _scope() => ProviderScope(
  overrides: [
    bibleDbForProvider.overrideWith(
      (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
    ),
    searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
  ],
  child: const BowserApp(),
);

void _desktop(WidgetTester tester, {double width = 1440, double height = 900}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Types a query into the new-tab search and opens the highlighted row.
/// The search field the current page offers: the new-tab inline field
/// when mounted, otherwise the browser bar's field (reading pages).
Finder _searchField(WidgetTester tester) {
  final inline = find.byKey(const ValueKey('new-tab-search-field'));
  if (inline.evaluate().isNotEmpty) return inline;
  return find.byKey(const ValueKey('browser-search-field-input'));
}

Future<void> _searchAndOpen(WidgetTester tester, String query) async {
  await tester.enterText(_searchField(tester), query);
  await tester.pumpAndSettle();
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

/// Opens the mobile study panel via the top-left sidebar button on reading
/// pages or the new-tab page's Tabs FAB.
Future<void> _openMobileTabs(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Open study panel'));
  await tester.pumpAndSettle();
}

/// Taps the sidebar's New tab button. The toolbar's reference address also
/// reads 'New tab' when nothing is open, so anchor on the button itself.
Future<void> _tapNewTab(WidgetTester tester) async {
  await tester.tap(
    find
        .ancestor(of: find.text('New tab'), matching: find.byType(ShadButton))
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('desktop sidebar toggles and keeps its state across resizing', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    // The workspace starts empty, so the shell opens on the new-tab page,
    // which reuses BrowserBar (sidebar toggle, translation picker, omnibox).
    expect(tester.getSize(find.byType(StudySidebar)).width, 240);
    expect(find.byType(EditableText), findsOneWidget);
    expect(find.byType(BrowserBar), findsOneWidget);
    expect(find.byType(TranslationControl), findsOneWidget);
    expect(find.byType(ReferenceChip), findsOneWidget);
    expect(find.byTooltip('Hide sidebar'), findsOneWidget);

    await _searchAndOpen(tester, 'john 1');
    final sidebarIcon = tester.widget<AssetIcon>(
      find.descendant(
        of: find.byTooltip('Hide sidebar'),
        matching: find.byType(AssetIcon),
      ),
    );
    expect(sidebarIcon.asset, 'assets/icons/sidebar.svg');
    await tester.tap(find.byTooltip('Hide sidebar'));
    await tester.pumpAndSettle();
    expect(find.byType(StudySidebar), findsNothing);
    expect(find.byTooltip('Show sidebar'), findsOneWidget);

    // Collapsed state survives a trip through the mobile panel.
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(StudySidebar)).width,
      ReadingLayout.sidebarOverlayWidth(390),
    );
    await tester.tap(find.byTooltip('Close study panel'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(find.byType(StudySidebar), findsNothing);
    await tester.tap(find.byTooltip('Show sidebar'));
    await tester.pumpAndSettle();
    expect(find.byType(StudySidebar), findsOneWidget);
    expect(find.byType(EditableText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop hints show and the bundled translation selector opens', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    // The New tab shortcut hint and the search field's enter hint.
    expect(
      find.byType(ShortcutHint),
      findsNWidgets(2),
    ); // sidebar ⌘T + inline ↵ (bar ⌘L is hidden on the new-tab page)
    // The selector rides on the reference address, so a page must be open.
    await _searchAndOpen(tester, 'john 1');
    final selector = find.byType(ShadSelect<String>).first;
    expect(tester.widget<ShadSelect<String>>(selector).enabled, isTrue);
    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(find.byType(ShadOption<String>), findsNWidgets(2));
    expect(find.widgetWithText(ShadOption<String>, 'BAB'), findsOneWidget);
    expect(find.widgetWithText(ShadOption<String>, 'KJV'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the translation selector switches between BAB and KJV', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'john 1');

    // BAB is the first bundled translation, so new tabs open in it.
    expect(
      find.descendant(
        of: find.byType(TranslationControl),
        matching: find.text('BAB'),
      ),
      findsOneWidget,
    );
    final selector = find.byType(ShadSelect<String>).first;
    expect(tester.widget<ShadSelect<String>>(selector).enabled, isTrue);
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadOption<String>, 'KJV'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.text('King James Version'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('was with God'),
      ),
      findsOneWidget,
    );

    // Switching back restores BAB.
    await tester.tap(find.byType(ShadSelect<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadOption<String>, 'BAB'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.text('Berean Annotated Bible (BAB)'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a persisted tab in a dropped translation resolves to BAB', (
    tester,
  ) async {
    _desktop(tester);
    final legacyTab = Tab(
      uuid: 'sample-0',
      history: const [
        StudyTab(
          title: 'John 1 ASV',
          kind: StudyTabKind.bible,
          resourceId: 'asv',
          location: Location(bookId: 'john', chapter: 1),
        ),
      ],
    );
    final library = StudyLibrary(
      activeSpaceId: 'space-legacy',
      spaces: [
        StudySpace(
          uuid: 'space-legacy',
          name: 'Default',
          tabs: [legacyTab],
          activeTabId: legacyTab.uuid,
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bibleDbForProvider.overrideWith(
            (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
          ),
          searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
          studyLibraryProvider.overrideWithValue(library),
        ],
        child: const BowserApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The unavailable anchor is re-anchored in place and loads immediately.
    expect(find.text('John 1 BAB'), findsWidgets);
    expect(find.text('John 1 ASV'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.text('Berean Annotated Bible (BAB)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('was with God'),
      ),
      findsOneWidget,
    );
    final selector = find.byType(ShadSelect<String>).first;
    expect(tester.widget<ShadSelect<String>>(selector).enabled, isTrue);
    expect(tester.takeException(), isNull);
  });

  // Unified reference chip: the translation selector sits inline in the wide
  // bar beside a single ReferenceChip that opens the full-screen reference
  // selector. Picking a book stages it in the chapter matrix; picking a
  // chapter navigates and closes the selector.
  testWidgets('book pick stages, chapter pick navigates; translation inline', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'john 1');

    // Translation is its own inline control in the bar, and every bar
    // control shares the exact same container height (issue #12 review).
    expect(find.byType(TranslationControl), findsOneWidget);
    final translationHeight = tester
        .getSize(find.byType(TranslationControl))
        .height;
    final referenceHeight = tester.getSize(find.byType(ReferenceChip)).height;
    final searchHeight = tester.getSize(find.byType(ReadingSearchField)).height;
    expect(translationHeight, equals(searchHeight));
    expect(referenceHeight, equals(searchHeight));

    // Tap the unified ReferenceChip to open the full-screen selector.
    await tester.tap(find.byType(ReferenceChip));
    await tester.pumpAndSettle();
    expect(find.byType(ReferenceSelector), findsOneWidget);
    expect(find.byType(BrowserBar), findsOneWidget);

    // Selecting Genesis updates the chapter matrix without navigating yet.
    await tester.tap(
      find
          .descendant(
            of: find.byType(ReferenceSelector),
            matching: find.text('Genesis'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('John 1 BAB'), findsWidgets);

    // Picking chapter 2 navigates and closes the selector.
    await tester.tap(
      find
          .descendant(
            of: find.byType(ReferenceSelector),
            matching: find.text('2'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ReferenceSelector), findsNothing);
    expect(find.text('Genesis 2 BAB'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  // Regression (issue #28): selecting chapter 1 of a newly staged book must
  // navigate instead of deselecting and resetting back to the previous book.
  testWidgets(
    'picking chapter 1 of a staged book navigates on desktop and mobile',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      await _searchAndOpen(tester, 'john 1');

      // Desktop: open selector, stage Genesis, pick chapter 1.
      await tester.tap(find.byType(ReferenceChip));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('Genesis'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('John 1 BAB'), findsWidgets);
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('1'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Genesis 1 BAB'), findsWidgets);
      expect(find.byType(ReferenceSelector), findsNothing);

      // Mobile: open the bottom reference chip, switch to NT, pick Matthew,
      // then pick chapter 1.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(MobileBrowserBar),
          matching: find.byType(ReferenceChip),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsOneWidget);
      await tester.tap(find.text('New Testament'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('Matthew'),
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
      expect(find.text('Matthew 1 BAB'), findsWidgets);
      expect(find.byType(ReferenceSelector), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow bar folds translation dropdown into full-screen selector',
    (tester) async {
      _desktop(tester, width: 900, height: 700);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      await _searchAndOpen(tester, 'john 1');

      // At 900px (`660px` main width <= 700px), TranslationControl folds out
      // of the bar so the search field stays comfortable, and appears inside
      // the full-screen reference selector.
      expect(find.byType(TranslationControl), findsNothing);
      await tester.tap(find.byType(ReferenceChip));
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsOneWidget);
      expect(find.byType(TranslationControl), findsOneWidget);
      expect(find.text('BAB'), findsWidgets);

      // Switch to OT, pick Genesis, pick chapter 2.
      await tester.tap(find.text('Old Testament'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('Genesis'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('2'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsNothing);
      expect(find.text('Genesis 2 BAB'), findsWidgets);

      // At 556px compact width (<= 700px), TranslationControl stays folded
      // out of the bottom bar and appears inside the reference selector.
      tester.view.physicalSize = const Size(556, 844);
      await tester.pumpAndSettle();
      expect(find.byType(TranslationControl), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(MobileBrowserBar),
          matching: find.byType(ReferenceChip),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsOneWidget);
      expect(find.byType(TranslationControl), findsOneWidget);
      expect(find.text('BAB'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('opens on the new-tab page and opens passages through search', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    expect(find.textContaining('Try John 1:1'), findsOneWidget);
    await _searchAndOpen(tester, 'john 1');
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('was with God'),
      ),
      findsOneWidget,
    );
    // The reading page attributes its text to the translation's own
    // metadata (title + license), not a hardcoded line. Scoped to the
    // reading view: the toolbar's selector shows the same title.
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.text('Berean Annotated Bible (BAB)'),
      ),
      findsOneWidget,
    );
    expect(
      find.text('Public domain (dedicated by AnnotatedBible.com)'),
      findsOneWidget,
    );
    // Chapter controls and the favourite heart sit on the search row.
    expect(find.byTooltip('Previous chapter'), findsOneWidget);
    expect(find.byTooltip('Next chapter'), findsOneWidget);
    expect(find.byTooltip('Favourite this chapter'), findsOneWidget);
    expect(find.byType(StudySpaceIcon), findsOneWidget);

    // A second passage opens as its own tab; the sidebar switches back.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'psalm 23');
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('my shepherd'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('John 1 BAB').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('was with God'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cmd+L focuses and pre-fills the browser-bar search', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'psalm 23');
    // The browser bar's search is the live field on the reading page.
    expect(find.byType(EditableText), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    // Cmd+L focuses the bar field, left blank on purpose: the address
    // dropdowns already name the current reference.
    expect(find.byType(EditableText), findsOneWidget);
    expect(
      tester
          .widget<ShadInput>(
            find.byKey(const ValueKey('browser-search-field-input')),
          )
          .controller!
          .text,
      isEmpty,
    );
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('my shepherd'),
      ),
      findsOneWidget,
      reason: 'the reading page stays mounted under the bar popover',
    );

    // Escape closes the results popover without leaving the reading page;
    // the bar field itself stays mounted.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('my shepherd'),
      ),
      findsOneWidget,
    );

    // Re-focus with Cmd+L before choosing.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsOneWidget);

    // Opening a passage from the overlay overrides the current tab —
    // Genesis replaces Psalms in the same tab, no second tab appears.
    await _searchAndOpen(tester, 'genesis 1');
    await tester.pumpAndSettle();
    expect(
      find.byType(EditableText),
      findsOneWidget,
      reason: 'the bar field stays; only its popover closed on choice',
    );
    expect(find.textContaining('Let there be light'), findsOneWidget);
    expect(find.textContaining('my shepherd'), findsNothing);
    expect(find.byType(PassageTab), findsOneWidget);
    expect(find.byTooltip('Close tab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing tabs focuses the previous MRU destination', (
    tester,
  ) async {
    _desktop(tester, width: 390, height: 844);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'john 1');
    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'genesis 1');
    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    expect(find.text('John 1 BAB'), findsOneWidget);
    // Sidebar row + the page header behind the drawer carry the full title;
    // the toolbar names the chapter alone — the id already shows in the
    // selector beside it.
    expect(find.text('Genesis 1 BAB'), findsNWidgets(2));
    expect(
      find.text('Genesis 1'),
      findsOneWidget,
    ); // bottom chip only (no top bar on mobile)

    // Closing Genesis 1 (opened from the new-tab page) returns to the
    // new-tab page, while John 1 stays open in the tabs drawer.
    await tester.tap(find.byTooltip('Close tab').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Let there be light'), findsNothing);
    expect(find.byType(EditableText), findsOneWidget);

    // Opening the tabs drawer shows John 1 still open; selecting it and then
    // closing it leaves the space empty and returns to the new-tab page at
    // rest with both searches surfaced as recents.
    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    expect(find.byType(PassageTab), findsOneWidget);
    await tester.tap(find.text('John 1 BAB'));
    await tester.pumpAndSettle();
    expect(find.textContaining('was with God'), findsOneWidget);

    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close tab'));
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsOneWidget);
    expect(find.byType(PassageTab), findsNothing);
    expect(find.byType(MobileBrowserBar), findsOneWidget);
    expect(find.text('1 search'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('search opens chapters, records history and shows counts', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    // Chapter completions appear inline below the field, number prefixes
    // included.
    await tester.enterText(_searchField(tester), 'genesis 2');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Genesis 2'), findsOneWidget);
    expect(find.text('Genesis 20'), findsOneWidget);

    // Enter opens the highlighted row; an unloaded chapter is honest about it.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('not loaded in this preview'),
      ),
      findsOneWidget,
    );
    expect(
      find.text('LAW'),
      findsOneWidget,
      reason: 'placeholder subtitle renders the book category as an uppercase eyebrow',
    );

    // The search landed in history at chapter granularity — and a
    // successful reference clears the stored query, so returning to the
    // new-tab page shows a fresh field with the recents: the sidebar tab
    // carries the translation ('Genesis 2 BAB'), the recents row names
    // the chapter alone.
    await _tapNewTab(tester);
    expect(find.text('Genesis 2 BAB'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(NewTabView),
        matching: find.text('Genesis 2'),
      ),
      findsOneWidget,
    );

    // A verse-level repeat folds into the same chapter entry.
    await tester.enterText(_searchField(tester), 'genesis 2:3');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Genesis 2:3'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await _tapNewTab(tester);
    // The verse panel the search opened belongs to the Genesis 2 tab —
    // the verse stays out of the tab chrome, not out of that tab's panel
    // — so it does not follow us here; the new-tab page's panel is its
    // own, and closed.
    expect(find.text('Genesis 2:3'), findsNothing);
    expect(find.byType(RightPanel), findsNothing);
    // Returning to the tab brings its verse panel back.
    await tester.tap(find.text('Genesis 2 BAB').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Genesis 2:3'),
      ),
      findsOneWidget,
    );
    await _tapNewTab(tester);
    // The recents show once the (cleared) field is empty.
    expect(find.text('Genesis 2 BAB'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(NewTabView),
        matching: find.text('Genesis 2'),
      ),
      findsOneWidget,
    );
    expect(find.text('2 searches'), findsOneWidget);
  });

  testWidgets('a verse search drops the verse from the tab and scrolls to it', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _searchAndOpen(tester, 'john 1:3');
    await tester.pumpAndSettle();
    // The header, the toolbar address and the sidebar row all name the
    // chapter — the verse never reaches the tab chrome. It does name the
    // right panel, which reads the verse across every installed
    // translation.
    expect(
      find.descendant(
        of: find.byType(PassageTab),
        matching: find.text('John 1:3'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(ChapterHeader),
        matching: find.text('John 1:3'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(ReferenceChip),
        matching: find.text('John 1:3'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('John 1:3'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(RightPanel), matching: find.text('BAB')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(RightPanel), matching: find.text('KJV')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.textContaining('All things were made by him'),
      ),
      findsNWidgets(2),
      reason: 'both bundled translations answer the verse',
    );
    // The panel closes quietly when asked — via the toolbar's toggle, now
    // that the panel carries no close control of its own.
    await tester.tap(find.byTooltip('Close panel'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsNothing);

    // The view is seated at verse 3, not the chapter top: the target row
    // sits high in the viewport with the chapter's tail below the fold.
    final verseTop = tester
        .getTopLeft(
          find.descendant(
            of: find.byType(ReadingView),
            matching: find.textContaining('All things were made by him'),
          ),
        )
        .dy;
    expect(verseTop, lessThan(220));
    expect(verseTop, greaterThan(ReadingLayout.toolbarHeight(false)));

    // A finer search on the same chapter navigates the same tab — no twin
    // tab appears, and the view follows the new anchor.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'john 1:14');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Close tab'), findsOneWidget);
    final lastVerseTop = tester
        .getTopLeft(
          find.descendant(
            of: find.byType(ReadingView),
            matching: find.textContaining('And the Word was made flesh'),
          ),
        )
        .dy;
    // Verse 14 sits lower on screen than verse 3 did — the row's height
    // and the chapter end clamp the deep target, but it did move to it.
    expect(lastVerseTop, greaterThan(verseTop));
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching tabs away and back keeps the scroll position', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    ScrollPosition readingPosition() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(ReadingView),
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    await _searchAndOpen(tester, 'genesis 1');
    await tester.pumpAndSettle();
    // The user scrolls down a while.
    await tester.drag(find.byType(ReadingView), const Offset(0, -300));
    await tester.pumpAndSettle();
    final scrolled = readingPosition().pixels;
    expect(scrolled, greaterThan(200));

    // Opening another chapter is another tab; the session switches to it.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'genesis 2');
    await tester.pumpAndSettle();
    expect(readingPosition().pixels, 0);

    // Returning to the first tab restores where the user left it — the
    // anchor is unchanged, so no re-seat to the chapter top.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'genesis 1');
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(readingPosition().pixels, greaterThan(200));

    // A fresh navigation in the same tab still seats the new anchor.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'genesis 1:3');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final verseTop = tester
        .getTopLeft(
          find.descendant(
            of: find.byType(ReadingView),
            matching: find.textContaining('Let there be light'),
          ),
        )
        .dy;
    expect(verseTop, greaterThan(ReadingLayout.toolbarHeight(false)));
  });

  testWidgets('chapter arrows walk, cross books, and grey at extremes', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    ShadIconButton arrow(String tooltip) => tester.widget<ShadIconButton>(
      find.descendant(
        of: find.byTooltip(tooltip),
        matching: find.byType(ShadIconButton),
      ),
    );

    // Within a book: Psalm 23 steps back to Psalm 22 — a chapter the fake
    // honestly does not carry (placeholder page), which is still a page.
    await _searchAndOpen(tester, 'psalm 23');
    expect(arrow('Previous chapter').onPressed, isNotNull);
    expect(arrow('Next chapter').onPressed, isNotNull);
    await tester.tap(find.byTooltip('Previous chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms 22 BAB'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('not loaded in this preview'),
      ),
      findsOneWidget,
    );
    // And forward again returns to the carried chapter.
    await tester.tap(find.byTooltip('Next chapter'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('my shepherd'),
      ),
      findsOneWidget,
    );

    // Across books: John 1 steps back into the end of Luke.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'john 1');
    await tester.tap(find.byTooltip('Previous chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Luke 24 BAB'), findsNWidgets(2));

    // Greyed extremes: Genesis 1 has nothing before it, and the last
    // chapter of the last book (Revelation 22) has nothing after it.
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'gen 1');
    expect(arrow('Previous chapter').onPressed, isNull);
    expect(arrow('Next chapter').onPressed, isNotNull);

    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'rev 22');
    await tester.tap(find.byTooltip('Previous chapter')); // Rev 21: walk back
    await tester.pumpAndSettle();
    expect(find.text('Revelation 21 BAB'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Next chapter'));
    await tester.pumpAndSettle();
    expect(arrow('Next chapter').onPressed, isNull);
    expect(arrow('Previous chapter').onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favourited chapters stage under the recents and in the panel', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _searchAndOpen(tester, 'psalm 23');
    // The heart is quiet until the chapter is saved.
    Icon heartOf(String tooltip) => tester.widget<Icon>(
      find.descendant(of: find.byTooltip(tooltip), matching: find.byType(Icon)),
    );
    expect(heartOf('Favourite this chapter').icon, Icons.favorite_border);
    await tester.tap(find.byTooltip('Favourite this chapter'));
    await tester.pumpAndSettle();
    expect(heartOf('Remove this chapter from favourites').icon, Icons.favorite);

    // The new-tab page at rest stages the favourites under the recents.
    await _tapNewTab(tester);
    expect(find.text('Favourites'), findsOneWidget);
    // The sidebar tab and the favourites row carry the translation id;
    // the recents row names the chapter alone.
    expect(find.text('Psalms 23 BAB'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(NewTabView),
        matching: find.text('Psalms 23'),
      ),
      findsOneWidget,
    );
    // The favourites row names the translation by its id, like every
    // other row — the full name is the reading page's attribution line.
    expect(
      find.descendant(
        of: find.byType(FavouritesSection),
        matching: find.text('BAB'),
      ),
      findsOneWidget,
    );
    // And it renders left, not in the button's centered text style.
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(FavouritesSection),
        matching: find.text('BAB'),
      ),
    );
    expect(paragraph.textAlign, TextAlign.start);

    // 'View all' hands the listing to the right panel.
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Psalms 23 BAB'),
      ),
      findsOneWidget,
    );
    // The panel row names the translation by its id too.
    expect(
      find.descendant(of: find.byType(RightPanel), matching: find.text('BAB')),
      findsOneWidget,
    );

    // The panel's heart removes the chapter; the panel answers honestly.
    await tester.tap(find.byTooltip('Remove from favourites'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No favourites yet'), findsOneWidget);
    await tester.tap(find.byTooltip('Close panel'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsNothing);
    expect(find.text('Favourites'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the right panel belongs to a tab: each tab carries its own', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _searchAndOpen(tester, 'john 1');
    await _tapNewTab(tester);
    await _searchAndOpen(tester, 'psalm 23');

    // The toggle opens the active tab's panel; on a bible tab the default
    // is the tab's verse — chapter and verse 1 — across the installs.
    await tester.tap(find.byTooltip('Open panel'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Psalms 23:1'),
      ),
      findsOneWidget,
    );
    // The verse arrows sit at the panel's bottom, greyed at the bounds.
    expect(find.byTooltip('Previous verse'), findsOneWidget);
    final previous = tester.widget<ShadIconButton>(
      find.descendant(
        of: find.byTooltip('Previous verse'),
        matching: find.byType(ShadIconButton),
      ),
    );
    expect(previous.onPressed, isNull);

    // Switching tabs swaps panel states: John 1 carries none, so its
    // panel is closed there...
    await tester.tap(find.text('John 1 BAB').first);
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsNothing);

    // ...and Psalms 23 still carries the panel it opened.
    await tester.tap(find.text('Psalms 23 BAB').first);
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsOneWidget);

    // Closing is the toolbar toggle's job, and the closed state travels
    // with the tab too: Psalms 23 stays closed when we return to it.
    await tester.tap(find.byTooltip('Close panel'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsNothing);
    await tester.tap(find.text('John 1 BAB').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open panel'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('John 1:1'),
      ),
      findsOneWidget,
    );
    // Closing retains the last request: reopening Psalms 23's panel
    // restores the verse parallels rather than starting over.
    await tester.tap(find.text('Psalms 23 BAB').first);
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsNothing);
    await tester.tap(find.byTooltip('Open panel'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Psalms 23:1'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets("the new-tab page's panel shows the favourites listing", (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    // The fresh workspace opens on the new-tab page. The toolbar toggle
    // opens its panel — the favourites listing, the page's own default.
    await tester.tap(find.byTooltip('Open panel'));
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsOneWidget);
    expect(find.textContaining('No favourites yet'), findsOneWidget);

    // A passage opened from here carries its own panel state: closed.
    await _searchAndOpen(tester, 'genesis 1');
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the panel toggle works on mobile, where the panel is full screen',
    (tester) async {
      _desktop(tester, width: 390, height: 844);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      // The mobile bottom bar stays below the panel surface, so the overflow
      // menu's panel toggle remains reachable while the panel covers content.
      await tester.tap(find.byTooltip('More controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open panel'));
      await tester.pumpAndSettle();
      expect(find.byType(RightPanel), findsOneWidget);
      await tester.tap(find.byTooltip('More controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Close panel'));
      await tester.pumpAndSettle();
      expect(find.byType(RightPanel), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  // Regression (issue #12 review): after the search popover has been
  // opened and closed, the arrow keys must walk chapters/verses again.
  // navMenuOpenProvider is synced from the popover's actual visibility,
  // so dismissal paths (Escape here) cannot leave it stuck true.
  testWidgets('arrow keys walk again after the search popover closes', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'john 1');

    // Focus the bar search (popover opens, arrows belong to the menu),
    // then Escape: popover closes, field unfocuses.
    await tester.tap(find.byKey(const ValueKey('browser-search-field-input')));
    await tester.pumpAndSettle();
    // The results menu is exactly as wide as the field (issue #12 review).
    final fieldWidth = tester
        .getSize(find.byKey(const ValueKey('browser-search-field-input')))
        .width;
    final menuWidth = tester
        .getSize(
          find
              .ancestor(
                of: find.byType(SuggestionList),
                matching: find.byType(SizedBox),
              )
              .first,
        )
        .width;
    expect(menuWidth, closeTo(fieldWidth, 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    // Left/right step chapters again.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('John 2 BAB'), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('John 1 BAB'), findsWidgets);

    // Up/down step verses within the chapter again.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    // Verse 3 seated: the verse panel neighbourhood shows John 1:3 text.
    expect(find.textContaining('was with God'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the panel steps verses and the toolbar retraces them', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    // The chapter's last verse: the next arrow greys at the bound, the
    // previous one is live.
    await _searchAndOpen(tester, 'genesis 50:14');
    await tester.pumpAndSettle();
    expect(find.byType(RightPanel), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Genesis 50:14'),
      ),
      findsOneWidget,
    );
    ShadIconButton arrow(String tooltip) => tester.widget<ShadIconButton>(
      find.descendant(
        of: find.byTooltip(tooltip),
        matching: find.byType(ShadIconButton),
      ),
    );
    expect(arrow('Next verse').onPressed, isNull);
    expect(arrow('Previous verse').onPressed, isNotNull);

    // Stepping moves the panel — onto the tab's own history.
    await tester.tap(find.byTooltip('Previous verse'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Genesis 50:13'),
      ),
      findsOneWidget,
    );

    // The toolbar Back retraces the verse step, Forward re-applies it.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Genesis 50:14'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Forward'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(RightPanel),
        matching: find.text('Genesis 50:13'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the toolbar arrows retrace the tab’s own history', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _searchAndOpen(tester, 'psalm 23');
    // A fresh tab: no history either way.
    ShadIconButton arrow(String tooltip) => tester.widget<ShadIconButton>(
      find.descendant(
        of: find.byTooltip(tooltip),
        matching: find.byType(ShadIconButton),
      ),
    );
    expect(arrow('Back').onPressed, isNull);
    expect(arrow('Forward').onPressed, isNull);

    // A chapter step pushes onto the tab's history; back is live, forward
    // is not.
    await tester.tap(find.byTooltip('Previous chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms 22 BAB'), findsNWidgets(2));
    expect(arrow('Back').onPressed, isNotNull);
    expect(arrow('Forward').onPressed, isNull);

    // Back returns to the chapter the tab opened with; Forward re-applies
    // the step.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('my shepherd'),
      ),
      findsOneWidget,
    );
    expect(arrow('Forward').onPressed, isNotNull);
    await tester.tap(find.byTooltip('Forward'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms 22 BAB'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the new-tab bar preserves its query while reading-tab bar starts blank',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      // A keyword search from the new-tab page is stored with its results.
      await _searchAndOpen(tester, 'shepherd');
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));
      await _tapNewTab(tester);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ShadInput>(
              find.byKey(const ValueKey('browser-search-field-input')),
            )
            .controller!
            .text,
        'shepherd',
      );
      expect(find.text('Psalms 23:1'), findsOneWidget);

      // Navigating to a reading tab clears the bar (never inherits the
      // new-tab query) and preserves the stored query for when we return.
      await tester.tap(find.text('Psalms 23 BAB').first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('browser-search-field-input')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ShadInput>(
              find.byKey(const ValueKey('browser-search-field-input')),
            )
            .controller!
            .text,
        isEmpty,
      );

      // Choosing a reference on a reading tab overrides the tab and never
      // overwrites the new-tab page's stored query.
      await _searchAndOpen(tester, 'genesis 1');
      await tester.pumpAndSettle();
      expect(find.textContaining('Let there be light'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('browser-search-field-input')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ShadInput>(
              find.byKey(const ValueKey('browser-search-field-input')),
            )
            .controller!
            .text,
        isEmpty,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      // Returning to the new-tab page restores the stored keyword query and
      // results; typing a new draft and navigating away preserves the draft.
      await _tapNewTab(tester);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ShadInput>(
              find.byKey(const ValueKey('browser-search-field-input')),
            )
            .controller!
            .text,
        'shepherd',
      );
      expect(find.text('Psalms 23:1'), findsOneWidget);

      await tester.enterText(_searchField(tester), 'light');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genesis 1 BAB').first);
      await tester.pumpAndSettle();
      await _tapNewTab(tester);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ShadInput>(
              find.byKey(const ValueKey('browser-search-field-input')),
            )
            .controller!
            .text,
        'light',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'desktop search bar auto-focuses on navigating to the new tab page',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      bool searchHasFocus() {
        final editable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('browser-search-field-input')),
            matching: find.byType(EditableText),
          ),
        );
        return editable.focusNode.hasFocus;
      }

      // Initial empty workspace lands on the new-tab page with focus in bar.
      expect(searchHasFocus(), isTrue);

      // Opening a reading tab unfocuses the bar.
      await _searchAndOpen(tester, 'john 1');
      expect(searchHasFocus(), isFalse);

      // Navigating back to the new-tab page auto-focuses the bar again.
      await _tapNewTab(tester);
      expect(searchHasFocus(), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the search field stays pinned while results scroll', (
    tester,
  ) async {
    _desktop(tester, height: 500);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    // Enough rows to overflow the window; scrolling the results must not
    // carry the field away.
    await tester.enterText(_searchField(tester), 'the');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final fieldTop = tester.getTopLeft(_searchField(tester)).dy;
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(_searchField(tester)).dy, fieldTop);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short prefixes show every matching book with a chapter', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await tester.enterText(_searchField(tester), 'jo');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    // No bare book rows: every match surfaces through its chapter rows.
    expect(find.text('John 1'), findsOneWidget);
    expect(find.text('Job 1'), findsOneWidget);
    expect(find.text('Joel 1'), findsOneWidget);
    expect(find.text('Joshua 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clicking a suggestion row opens it, not just Enter', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await tester.enterText(_searchField(tester), 'gen 1');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Genesis 10'), findsOneWidget);
    // A plain tap suffices: the results are inline in the page and never
    // unmount under the pointer when the field unfocuses.
    await tester.tap(find.text('Genesis 10'));
    await tester.pumpAndSettle();
    // Genesis 10 is valid but unloaded: the honest placeholder page opens.
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('not loaded in this preview'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('bad spellings never open a tab', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await tester.enterText(_searchField(tester), 'generis');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('No matching book'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    // Still on the new-tab state: nothing opened, nothing recorded.
    expect(find.textContaining('Try John 1:1'), findsOneWidget);
    expect(find.byType(PassageTab), findsNothing);

    await tester.enterText(_searchField(tester), 'genesis 51');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Genesis has 50 chapters'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(PassageTab), findsNothing);
  });

  testWidgets('keyword searches surface matching verses and open them', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await tester.enterText(_searchField(tester), 'shepherd');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // The keyword group leads when no reference matched, with a 'Verses'
    // category heading and naive snippet. One row per reference — the
    // same verse in several translations is deduplicated.
    expect(find.text('Verses'), findsOneWidget);
    expect(find.text('Psalms 23:1'), findsOneWidget);
    expect(find.textContaining('shepherd'), findsWidgets);

    // Submitting opens the verse's chapter seated at the verse.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23 BAB'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.textContaining('my shepherd'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reference queries omit keyword verse hits when query matches a reference',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      await tester.enterText(_searchField(tester), 'john');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Reference completions show.
      expect(find.text('John 1'), findsOneWidget);

      // Keyword verse hits ('Verses' heading and verse snippets) are omitted.
      expect(find.text('Verses'), findsNothing);
      expect(find.text('John 1:6'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('search suggestions are debounced by 125ms', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await tester.enterText(_searchField(tester), 'shepherd');
    // Pump 50ms — debouncer has not fired yet, no suggestions shown yet.
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Verses'), findsNothing);
    expect(find.text('Psalms 23:1'), findsNothing);

    // Pump past the 125ms threshold (another 100ms).
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Verses'), findsOneWidget);
    expect(find.text('Psalms 23:1'), findsOneWidget);
  });

  testWidgets(
    'Enter key immediately submits search even before debounce timer fires',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      await tester.enterText(_searchField(tester), 'shepherd');
      // Immediate Enter without waiting for the debounce timer:
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));
    },
  );

  testWidgets(
    'Cmd+T and Ctrl+T open a new tab; Cmd+L focuses the in-tab search',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      // Open John 1 tab.
      await _searchAndOpen(tester, 'john 1');
      expect(find.text('John 1 BAB'), findsNWidgets(2));

      // Press Cmd+T to open a new tab.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();

      // New-tab view is mounted and reference address shows 'New tab'.
      expect(find.text('New tab'), findsWidgets);
      expect(find.text('Go to a passage or search your books'), findsOneWidget);

      // Open John 1 again.
      await _searchAndOpen(tester, 'john 1');
      expect(find.text('John 1 BAB'), findsNWidgets(2));

      // Press Ctrl+T to open a new tab.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('New tab'), findsWidgets);
      expect(find.text('Go to a passage or search your books'), findsOneWidget);

      // Open John 1 again.
      await _searchAndOpen(tester, 'john 1');
      expect(find.text('John 1 BAB'), findsNWidgets(2));

      // Press Cmd+L to focus the browser-bar search: it pre-fills the
      // current reference on the reading page — no redirect.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsOneWidget);
      expect(
        find.textContaining('my shepherd'),
        findsNothing,
        reason: 'psalm 23 is a different tab; john 1 stays mounted',
      );
      expect(
        find.descendant(
          of: find.byType(ReadingView),
          matching: find.textContaining('was with God'),
        ),
        findsOneWidget,
      );
      // Escape closes the results popover without leaving the tab.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ReadingView),
          matching: find.textContaining('was with God'),
        ),
        findsOneWidget,
      );

      // On the new-tab state Cmd+L focuses the page's own inline field.
      await _tapNewTab(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsOneWidget);
    },
  );

  testWidgets(
    'Ctrl+Tab shows deferred MRU overlay after delay, supports Esc/click, and Cmd/Ctrl+W closes in MRU order',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      await _searchAndOpen(tester, 'john 1');
      await _tapNewTab(tester);
      await _searchAndOpen(tester, 'psalm 23');
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));

      // MRU stack: [Psalms 23, new-tab, John 1].
      // Holding Ctrl and tapping Tab keeps Psalms 23 calm underneath and does
      // not flash the overlay before the 80ms delay elapses.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 30));
      expect(find.byKey(const ValueKey('tab-switcher-overlay')), findsNothing);
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));

      // Once the delay elapses, the overlay appears with all 3 MRU cards.
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find.byKey(const ValueKey('tab-switcher-overlay')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('tab-switcher-card-new-tab')),
        findsOneWidget,
      );

      // Pressing Escape cancels without switching away from Psalms 23.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tab-switcher-overlay')), findsNothing);
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));

      // Hold Ctrl, step Tab -> new-tab -> John 1, then Shift+Tab -> new-tab,
      // then Tab -> John 1. Releasing Ctrl commits John 1 to the top:
      // [John 1, Psalms 23, new-tab].
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('tab-switcher-overlay')),
        findsOneWidget,
      );
      // Underlying page is still Psalms 23 until Ctrl is released.
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));

      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tab-switcher-overlay')), findsNothing);
      expect(find.text('John 1 BAB'), findsNWidgets(2));

      // Quick single-tap Ctrl+Tab (< 80ms) switches straight back to Psalms 23
      // without ever showing the overlay.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byKey(const ValueKey('tab-switcher-overlay')), findsNothing);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));

      // MRU is now [Psalms 23, John 1, new-tab]. Cmd+W closes Psalms 23 and
      // focuses John 1.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.text('Psalms 23 BAB'), findsNothing);
      expect(find.text('John 1 BAB'), findsNWidgets(2));

      // Opening Genesis 1 from the new-tab page and closing it returns to the
      // new-tab page (MRU: [Genesis 1, new-tab, John 1]).
      await _tapNewTab(tester);
      await _searchAndOpen(tester, 'genesis 1');
      expect(find.text('Genesis 1 BAB'), findsNWidgets(2));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.text('Genesis 1 BAB'), findsNothing);
      expect(find.text('Go to a passage or search your books'), findsOneWidget);

      // Select John 1, then Ctrl+W closes the last tab, returning to the
      // new-tab page.
      await tester.tap(find.text('John 1 BAB'));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('John 1 BAB'), findsNothing);
      expect(find.text('Go to a passage or search your books'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Cmd+S and Ctrl+S toggle the sidebar on desktop and sheet on compact',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();

      // Desktop: sidebar starts visible.
      expect(find.byType(StudySidebar), findsOneWidget);

      // Cmd+S hides the desktop sidebar.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.byType(StudySidebar), findsNothing);

      // Ctrl+S shows the desktop sidebar again.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(StudySidebar), findsOneWidget);

      // Alt+Ctrl+S is ignored so AltGr / Option combos fall through.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(StudySidebar), findsOneWidget);

      // Compact: resize to phone viewport; panel starts closed.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);

      // Cmd+S opens the mobile study panel sheet.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsOneWidget);
      expect(find.byType(StudySidebar), findsOneWidget);

      // Cmd+S again closes the sheet.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);

      // Ctrl+S opens it, Alt+Ctrl+S is ignored, Ctrl+S closes it.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'shortcut hints follow hardware keyboard connection across screen sizes',
    (tester) async {
      // Large screen on Android without a keyboard (e.g. tablet): no hints.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      _desktop(tester);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNothing);

      // A hardware key event reveals the shortcut hints dynamically.
      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNWidgets(2));

      // Compact screen on macOS (narrow desktop window) still shows hints.
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      _desktop(tester, width: 390, height: 844);
      await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: _scope()));
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsOneWidget); // inline ↵
      await _openMobileTabs(tester);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ShadSheet),
          matching: find.byType(ShortcutHint),
        ),
        findsOneWidget, // sidebar ⌘ T
      );
      await tester.tap(find.byTooltip('Close study panel'));
      await tester.pumpAndSettle();

      // Built-in mouse detection on iOS toggles hints live on attach/detach.
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      _desktop(tester);
      await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: _scope()));
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNothing);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(100, 100));
      addTearDown(mouse.removePointer);
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNWidgets(2));

      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('arrows walk chapters sideways and verses up and down', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _searchAndOpen(tester, 'psalm 23');
    // The search field unmounts with the new-tab page, so the reading page
    // owns the arrows.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 24 BAB'), findsNWidgets(2));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23 BAB'), findsNWidgets(2));

    // Up/down walk the tab's verse within the chapter, mirrored by the
    // panel's verse view.
    await tester.tap(find.byTooltip('Open panel'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23:1'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23:2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23:1'), findsOneWidget);
    // The bound is the greyed extreme: no wrap, no error.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23:1'), findsOneWidget);

    // An open search overlay owns the arrows (the caret, the suggestion
    // list) — the page underneath must not step.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23 BAB'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme toggle cycles and study-space previews work', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    ThemeMode? modeOf() =>
        tester.widget<ShadApp>(find.byType(ShadApp)).themeMode;
    expect(modeOf(), ThemeMode.light);

    // The browser bar's theme button cycles light → dark → auto → light.
    await tester.tap(find.byTooltip('Switch to dark theme'));
    await tester.pumpAndSettle();
    expect(modeOf(), ThemeMode.dark);
    await tester.tap(find.byTooltip('Follow the system theme'));
    await tester.pumpAndSettle();
    expect(modeOf(), ThemeMode.system);
    await tester.tap(find.byTooltip('Switch to light theme'));
    await tester.pumpAndSettle();
    expect(modeOf(), ThemeMode.light);

    // One empty space ships: the switcher lists only Default.
    await tester.tap(find.byTooltip('Switch study space'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms & prayer'), findsNothing);
    expect(find.text('Beginnings'), findsNothing);
    await tester.tap(find.widgetWithText(ShadButton, 'Default'));
    await tester.pumpAndSettle();
    expect(find.text('Default'), findsNWidgets(2));
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(700, 700),
    const Size(844, 390),
    const Size(1024, 768),
  ]) {
    testWidgets('fits ${size.width} wide reading and new-tab states', (
      tester,
    ) async {
      _desktop(tester, width: size.width, height: size.height);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (size.width <= 700 || size.height < 480) {
        expect(find.byType(ShortcutHint), findsNothing);
        await _openMobileTabs(tester);
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(StudySidebar)).width,
          ReadingLayout.sidebarOverlayWidth(size.width),
        );
      } else {
        expect(find.byType(StudySidebar), findsOneWidget);
      }
      // The sidebar's New tab button keeps the new-tab state; from the
      // drawer it closes the panel on its way.
      await _tapNewTab(tester);
      expect(find.byType(EditableText), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a short landscape handset reads in the compact shell', (
    tester,
  ) async {
    _desktop(tester, width: 844, height: 390);
    // Simulate the status/navigation bars a handset landscape sheet gives up.
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'psalm 23');
    expect(find.byType(StudySidebar), findsNothing);
    expect(find.byType(MobileBrowserBar), findsOneWidget);
    expect(find.byType(BrowserBar), findsNothing);
    expect(find.textContaining('my shepherd'), findsOneWidget);

    // The study panel opens as a drawer-width sheet and fits vertically.
    await _openMobileTabs(tester);
    expect(
      tester.getSize(find.byType(StudySidebar)).width,
      ReadingLayout.sidebarOverlayWidth(844),
    );
    expect(find.byType(StudySidebar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Close study panel'));
    await tester.pumpAndSettle();
    expect(find.byType(ShadSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phones show a tab count before the overflow menu and overlay the sidebar',
    (tester) async {
      _desktop(tester, width: 390, height: 844);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      await _searchAndOpen(tester, 'john 1');

      // The reading page's bottom bar carries a rounded tab-count box just
      // before the overflow menu instead of a top-left sidebar button.
      expect(find.byType(BrowserBar), findsNothing);
      expect(find.byType(MobileBrowserBar), findsOneWidget);
      final tabsButton = find.descendant(
        of: find.byType(MobileBrowserBar),
        matching: find.byTooltip('Open study panel'),
      );
      expect(tabsButton, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MobileBrowserBar),
          matching: find.text('1'),
        ),
        findsOneWidget,
        reason: 'one open tab is shown inside the tab-count box',
      );
      final tabsCenter = tester.getCenter(tabsButton);
      final moreCenter = tester.getCenter(find.byTooltip('More controls'));
      expect(tabsCenter.dx, lessThan(moreCenter.dx));
      expect(tabsCenter.dy, moreCenter.dy);

      // It opens a partial-width overlay, leaving the reading surface beside it.
      await tester.tap(tabsButton);
      await tester.pumpAndSettle();
      expect(find.byType(StudySidebar), findsOneWidget);
      expect(
        tester.getSize(find.byType(StudySidebar)).width,
        ReadingLayout.sidebarOverlayWidth(390),
      );
      expect(
        ReadingLayout.sidebarOverlayWidth(390),
        lessThan(390),
        reason: 'the phone study panel overlays rather than filling the screen',
      );
      await tester.tap(find.byTooltip('Close study panel'));
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);

      // The bottom overflow menu no longer carries a Tabs row.
      await tester.tap(find.byTooltip('More controls'));
      await tester.pumpAndSettle();
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Tabs'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mobile panel selects tabs and spaces, and supports close and Escape',
    (tester) async {
      _desktop(tester, width: 390, height: 844);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNothing);

      // Open a passage first: the panel lists it as a selectable tab. The
      // title comes from the book pack, so Psalms — not the fixture's
      // hand-written 'Psalm 23'.
      await _searchAndOpen(tester, 'psalm 23');
      await _openMobileTabs(tester);
      await tester.pumpAndSettle();
      expect(find.byType(StudySidebar), findsOneWidget);
      // The tab row and the page header behind the drawer carry the full
      // title; the toolbar names the chapter alone.
      expect(find.text('Psalms 23 BAB'), findsNWidgets(2));
      await tester.tap(find.text('Psalms 23 BAB').last);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);
      expect(find.textContaining('my shepherd'), findsOneWidget);

      // Only Default exists to switch to; selecting it changes nothing.
      await _openMobileTabs(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch study space'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ShadButton, 'Default'));
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);
      expect(find.textContaining('my shepherd'), findsOneWidget);

      await _openMobileTabs(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close study panel'));
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);

      await _openMobileTabs(tester);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);

      await _openMobileTabs(tester);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ShadSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  // Mobile bottom bar keeps the browser bar anchored while toggling the
  // full-screen reference selector above it.
  testWidgets(
    'mobile bottom bar reference selector opens, toggles closed, and navigates',
    (tester) async {
      _desktop(tester, width: 390, height: 844);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      await _searchAndOpen(tester, 'john 1');

      // Open the full-screen reference selector from the bottom bar chip.
      final chip = find.descendant(
        of: find.byType(MobileBrowserBar),
        matching: find.byType(ReferenceChip),
      );
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsOneWidget);
      expect(find.byType(MobileBrowserBar), findsOneWidget);

      // Tapping the reference chip again toggles the selector closed.
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsNothing);

      // Reopen, switch to Old Testament, pick Genesis, pick chapter 2.
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.byType(ReferenceSelector), findsOneWidget);
      await tester.tap(find.text('Old Testament'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('Genesis'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(ReferenceSelector),
              matching: find.text('2'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Genesis 2 BAB'), findsWidgets);
      expect(find.byType(ReferenceSelector), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('resizing an open mobile panel restores the desktop sidebar', (
    tester,
  ) async {
    _desktop(tester, width: 390, height: 844);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1100, 844);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Open study panel'), findsNothing);
    expect(find.byType(StudySidebar), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(StudySidebar), findsNothing);
    await _openMobileTabs(tester);
    await tester.pumpAndSettle();
    expect(find.byType(StudySidebar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ghost row labels sit left and the trigger border paints', (
    tester,
  ) async {
    // Two shadcn traps the chrome depends on: ShadButton wraps its content
    // in a *centered* DefaultTextStyle, so any label that fills the button
    // (expands/Expanded) must pin its own alignment — a filling text box
    // sits in the same place either way, so this asserts the rendered
    // paragraph, not the box; and a ShadBorderSide with a null width
    // renders `BorderSide.none` — a border that is configured but invisible.
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await _searchAndOpen(tester, 'psalm 23');

    void expectStartAligned(Finder label, String what) {
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(
        paragraph.textAlign,
        TextAlign.start,
        reason: '$what must render left, not inherit the button center',
      );
    }

    // The sidebar tab title.
    expectStartAligned(
      find.descendant(
        of: find.byType(PassageTab),
        matching: find.text('Psalms 23 BAB'),
      ),
      'the sidebar tab title',
    );

    // The sidebar's New tab row.
    expectStartAligned(find.text('New tab'), 'the New tab label');

    // The browser-bar search field: left-aligned hint, and a border that
    // actually renders on the shared bar-control container.
    final hint = find.text('Go to a passage or search your books');
    expectStartAligned(hint, 'the bar search hint');
    final box = tester.widget<Container>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('browser-search-field-input')),
            matching: find.byType(Container),
          )
          .first,
    );
    final border = (box.decoration as BoxDecoration?)?.border as Border?;
    expect(
      border,
      isNotNull,
      reason: 'the trigger is configured with a border',
    );
    expect(
      border!.top,
      isNot(equals(BorderSide.none)),
      reason: 'a null width would render BorderSide.none — an invisible border',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('KJV rich tags render without leaking wrappers', (tester) async {
    _desktop(tester);
    final anchor = Tab(
      uuid: 'sample-0',
      history: const [
        StudyTab(
          title: 'Psalms 1 KJV',
          kind: StudyTabKind.bible,
          resourceId: 'kjv',
          location: Location(bookId: 'ps', chapter: 1),
        ),
      ],
    );
    final library = StudyLibrary(
      activeSpaceId: 'space-kjv',
      spaces: [
        StudySpace(
          uuid: 'space-kjv',
          name: 'Default',
          tabs: [anchor],
          activeTabId: anchor.uuid,
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bibleDbForProvider.overrideWith(
            (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
          ),
          searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
          pageStoreProvider.overrideWithValue(_KjvMarkupPageStore()),
          studyLibraryProvider.overrideWithValue(library),
        ],
        child: const BowserApp(),
      ),
    );
    await tester.pumpAndSettle();

    // No raw Strong's wrappers, divine-name tags, poetry tags or line tags
    // leak into the reading page or its heading.
    expect(find.textContaining('<w'), findsNothing);
    expect(find.textContaining('strong='), findsNothing);
    expect(find.textContaining('<nd>'), findsNothing);
    expect(find.textContaining('<q1>'), findsNothing);
    expect(find.textContaining('A Psalm of David'), findsOneWidget);

    final rich = tester.widget<Text>(
      find
          .byWidgetPredicate(
            (widget) =>
                widget is Text &&
                widget.textSpan != null &&
                widget.textSpan!.toPlainText().contains('LORD God'),
          )
          .first,
    );
    final plain = rich.textSpan!.toPlainText();
    expect(plain, contains('And LORD God said, Let there be light.'));
    expect(plain, isNot(contains('\u2003And')));
    // The verse number carries the poetry line's one-em indent (19px at the
    // desktop reading size), moving with the tab.
    final verseNumber = (rich.textSpan! as TextSpan).children!
        .whereType<WidgetSpan>()
        .first;
    final versePadding = (verseNumber.child as Padding).padding as EdgeInsets;
    expect(versePadding.left, 19);
    TextSpan? spanWith(String text) {
      TextSpan? visit(InlineSpan span) {
        if (span is TextSpan) {
          if (span.text != null && span.text!.contains(text)) return span;
          for (final child in span.children ?? const <InlineSpan>[]) {
            final found = visit(child);
            if (found != null) return found;
          }
        }
        return null;
      }

      return visit(rich.textSpan!);
    }

    final divine = spanWith('LORD')!;
    expect(divine.style!.fontWeight, FontWeight.w600);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the right panel omits footnotes and leaves cross-references unclickable',
    (tester) async {
      _desktop(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bibleDbForProvider.overrideWith(
              (ref, resourceId) async => _MarkupPanelBibleDB(resourceId),
            ),
            searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
          ],
          child: const BowserApp(),
        ),
      );
      await tester.pumpAndSettle();
      await _searchAndOpen(tester, 'john 1');
      if (find.byType(RightPanel).evaluate().isEmpty) {
        await tester.tap(find.byTooltip('Open panel'));
        await tester.pumpAndSettle();
      }
      expect(find.byType(RightPanel), findsOneWidget);

      // Verse text is shown without footnotes/footnote markers, and the
      // cross-reference annotation has no tap recognizer here.
      final panelTexts = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(RightPanel),
          matching: find.byType(Text),
        ),
      );
      bool hasRecognizer(InlineSpan span) {
        if (span is! TextSpan) return false;
        if (span.recognizer != null) return true;
        return (span.children ?? const <InlineSpan>[]).any(hasRecognizer);
      }

      final verseTexts = panelTexts.where(
        (text) =>
            text.textSpan != null &&
            text.textSpan!.toPlainText().contains('Read Rev 7:17.'),
      );
      expect(verseTexts, isNotEmpty);
      for (final verse in verseTexts) {
        final span = verse.textSpan!;
        expect(span.toPlainText(), 'Read Rev 7:17.');
        expect(span.toPlainText(), isNot(contains('See Revelation')));
        expect(span.toPlainText(), isNot(contains('a ')));
        expect(hasRecognizer(span), isFalse);
      }
      expect(
        find.descendant(
          of: find.byType(RightPanel),
          matching: find.textContaining('See Revelation'),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'annotation styling is quiet and cross-reference links open tabs',
    (tester) async {
      _desktop(tester);
      final anchor = Tab(
        uuid: 'sample-0',
        history: const [
          StudyTab(
            title: 'Psalms 23 BAB',
            kind: StudyTabKind.bible,
            resourceId: 'bab',
            location: Location(bookId: 'ps', chapter: 23),
          ),
        ],
      );
      final library = StudyLibrary(
        activeSpaceId: 'space-links',
        spaces: [
          StudySpace(
            uuid: 'space-links',
            name: 'Default',
            tabs: [anchor],
            activeTabId: anchor.uuid,
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bibleDbForProvider.overrideWith(
              (ref, resourceId) async => FakeBibleDB(resourceId: resourceId),
            ),
            searchIndexProvider.overrideWith((ref) async => FakeSearchIndex()),
            pageStoreProvider.overrideWithValue(_MarkupToggleIteratorStore()),
            studyLibraryProvider.overrideWithValue(library),
          ],
          child: const BowserApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Curly gloss braces are gone and cross-reference/footnote links have
      // tap recognizers; the gloss has its own accent and annotations are
      // smaller than body text.
      expect(
        find.descendant(
          of: find.byType(ReadingView),
          matching: find.textContaining('{YHWH}'),
        ),
        findsOneWidget,
      );
      final rich = tester.widget<Text>(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  widget.textSpan != null &&
                  widget.textSpan!.toPlainText().contains('The LORD'),
            )
            .first,
      );
      final plain = rich.textSpan!.toPlainText();
      expect(
        plain,
        contains('The LORD {YHWH} is my shepherd (shepherd) Rev 7:17.'),
      );
      TextSpan? spanWith(String text) {
        TextSpan? visit(InlineSpan span) {
          if (span is TextSpan) {
            if (span.text == text || (span.text?.contains(text) ?? false)) {
              return span;
            }
            for (final child in span.children ?? const <InlineSpan>[]) {
              final found = visit(child);
              if (found != null) return found;
            }
          }
          return null;
        }

        return visit(rich.textSpan!);
      }

      final scheme = quietColorScheme(false);
      final gloss = spanWith('{YHWH}')!;
      expect(gloss.style!.color, scheme.annotation);
      expect(gloss.style!.fontSize, 19);
      final annotation = spanWith('(shepherd)')!;
      expect(annotation.style!.color, scheme.mutedForeground);
      expect(annotation.style!.fontSize!, lessThan(19));
      final crossref = spanWith('Rev 7:17')!;
      expect(crossref.recognizer, isA<TapGestureRecognizer>());
      final footnoteLink = spanWith('Revelation 7:17')!;
      expect(footnoteLink.recognizer, isA<TapGestureRecognizer>());

      (crossref.recognizer as TapGestureRecognizer).onTap!();
      await tester.pumpAndSettle();
      expect(find.text('Revelation 7 BAB'), findsWidgets);
      expect(find.byType(PassageTab), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}

/// A page store for the annotation link test: Psalm 23 carries braces,
/// annotations, a cross-reference annotation and a footnote link; other
/// targets render a plain page.
final class _MarkupToggleIteratorStore implements PageStore {
  @override
  Future<TabPage?> pageFor(StudyTab tab) async {
    if (tab.location?.bookId == 'ps') {
      return TabPage(
        title: tab.title,
        passages: const [
          Passage(
            start: 1,
            end: 1,
            text:
                '<p/>The LORD <ann>{YHWH}</ann> is my shepherd '
                '<ann>(shepherd)</ann> <ann><Rev 7:17></ann>.'
                '<sup>a</sup><br/>'
                '<note>a See <x>Revelation 7:17</x>.</note>',
          ),
        ],
      );
    }
    return TabPage(
      title: tab.title,
      passages: const [Passage(start: 1, end: 1, text: 'Target page.')],
    );
  }
}

/// KJV-like rich markup for the renderer test: poetry line, Strong's words,
/// a divine name, italics, a footnote and heading markup.
final class _KjvMarkupPageStore implements PageStore {
  @override
  Future<TabPage?> pageFor(StudyTab tab) async => TabPage(
    title: tab.title,
    subtitle: 'The Book of Psalms',
    passages: const [
      Passage(
        start: 1,
        end: 1,
        heading: 'A <w strong="H4210">Psalm</w> of <w strong="H1732">David</w>',
        text:
            '<p/><q1>And <nd><w strong="H3068">LORD</w></nd> '
            '<w strong="H0430">God</w> said, <i>Let there be light</i>.</q1>'
            '<sup>a</sup><br/><note>a (1.1) Heb. '
            '<w strong="H0216">light</w></note>',
      ),
    ],
  );
}

/// BibleDB carrying markup, used to check how the verse panel trims verses.
final class _MarkupPanelBibleDB implements BibleDB {
  _MarkupPanelBibleDB(this.resourceId);

  final String resourceId;
  final _fallback = const FakeBibleDB();

  @override
  Future<List<Book>> books() => _fallback.books();

  @override
  Future<List<int>> chapters(String bookId) => _fallback.chapters(bookId);

  @override
  Future<List<int>> verses(String bookId, int chapter) =>
      _fallback.verses(bookId, chapter);

  @override
  Future<List<Passage>> verseRows(String bookId, int chapter) async {
    if (bookId == 'john' && chapter == 1) {
      return const [
        Passage(
          start: 1,
          end: 1,
          text:
              '<p/>Read <ann><Rev 7:17></ann>.<sup>a</sup><br/>'
              '<note>a See <x>Revelation 7:17</x>.</note>',
        ),
      ];
    }
    return _fallback.verseRows(bookId, chapter);
  }

  @override
  Future<Map<String, String>> meta() async {
    final base = await _fallback.meta();
    return {...base, 'id': resourceId};
  }
}
