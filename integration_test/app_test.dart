import 'package:bowser/data/fixtures.dart';
import 'package:bowser/data/hive/hive_favourites_store.dart';
import 'package:bowser/data/hive/hive_space_records_store.dart';
import 'package:bowser/data/hive/hive_study_library_store.dart';
import 'package:bowser/data/hive/hive_user_prefs_store.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/new_tab_view.dart';
import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:bowser/ui/reading_view.dart';
import 'package:bowser/ui/reference_selector/desktop_reference_selector.dart';
import 'package:bowser/ui/reference_selector/mobile_reference_selector.dart';
import 'package:bowser/ui/reference_selector/reference_selector.dart';
import 'package:bowser/ui/toolbar/browser_bar.dart';
import 'package:bowser/ui/widgets/icons/book_icon.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';

/// Pumps frames until [finder] matches at least one widget, or throws after
/// [timeout]. Real-device SQLite install and async providers run on real wall
/// time rather than fake async, so polling avoids flaky fixed sleeps.
Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  throw TestFailure('Timed out waiting for $finder');
}

/// Pumps frames until [finder] matches no widgets, or throws after [timeout].
Future<void> _pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  throw TestFailure('Timed out waiting for $finder to disappear');
}

/// Mounts the real [BowserApp] against the bundled SQLite library and FTS5
/// index, using fresh in-memory session stores so each E2E flow starts clean.
Future<void> _pumpFreshApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        studyLibraryProvider.overrideWithValue(buildDefaultLibrary()),
      ],
      child: const BowserApp(),
    ),
  );
  await _pumpUntilFound(tester, find.byType(NewTabView));
}

Finder _referenceChip() => find.byKey(const ValueKey('browser-reference-chip'));

Future<void> _openReferenceSelector(WidgetTester tester) async {
  await _pumpUntilFound(tester, _referenceChip());
  await tester.tap(_referenceChip());
  await _pumpUntilFound(tester, find.byType(ReferenceSelector));
  // Wait for the bundled bookshelf to finish loading from SQLite.
  await _pumpUntilFound(
    tester,
    find.descendant(
      of: find.byType(ReferenceSelector),
      matching: find.byType(BookIcon),
    ),
  );
}

bool _isMobileSelector(WidgetTester tester) =>
    find.byType(MobileReferenceSelector).evaluate().isNotEmpty;

/// Selects a book and opens [chapter] from an already-open [ReferenceSelector],
/// handling both mobile 3-step and desktop split layouts.
Future<void> _pickChapterInSelector(
  WidgetTester tester, {
  required String bookName,
  required int chapter,
  required bool newTestament,
}) async {
  final selector = find.byType(ReferenceSelector);
  if (_isMobileSelector(tester)) {
    final tabLabel = newTestament ? 'New Testament' : 'Old Testament';
    await tester.tap(
      find.descendant(of: selector, matching: find.text(tabLabel)),
    );
    await tester.pumpAndSettle();
  }

  final bookFinder = find
      .descendant(of: selector, matching: find.text(bookName))
      .first;
  await tester.ensureVisible(bookFinder);
  await tester.pumpAndSettle();
  await tester.tap(bookFinder);
  await tester.pumpAndSettle();

  final chapterFinder = find
      .descendant(of: selector, matching: find.text('$chapter'))
      .first;
  await tester.ensureVisible(chapterFinder);
  await tester.pumpAndSettle();
  await tester.tap(chapterFinder);
  await _pumpUntilGone(tester, selector);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // On iOS simulators with remote accessibility, the platform can flip
  // `platformDispatcher.semanticsEnabled` from false to true during the first
  // test (adding a process-wide SemanticsHandle). Holding a bootstrap handle
  // and releasing it once the platform owns one keeps the handle delta zero
  // while still catching any real widget-level SemanticsHandle leaks.
  SemanticsHandle? bootstrapSemantics;
  if (!binding.platformDispatcher.semanticsEnabled) {
    bootstrapSemantics = binding.ensureSemantics();
  }

  void testE2E(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(description, (tester) async {
      try {
        await body(tester);
      } finally {
        if (bootstrapSemantics != null &&
            binding.platformDispatcher.semanticsEnabled) {
          bootstrapSemantics!.dispose();
          bootstrapSemantics = null;
        }
      }
    });
  }

  tearDownAll(() {
    bootstrapSemantics?.dispose();
    bootstrapSemantics = null;
    var passed = 0;
    var failed = 0;
    for (final entry in binding.results.entries) {
      final ok = entry.value == 'success';
      if (ok) {
        passed++;
        debugPrint('BOWSER_E2E_RESULT: PASS ${entry.key}');
      } else {
        failed++;
        debugPrint('BOWSER_E2E_RESULT: FAIL ${entry.key} :: ${entry.value}');
      }
    }
    debugPrint(
      'BOWSER_E2E_SUMMARY: passed=$passed failed=$failed total=${passed + failed}',
    );
  });

  testE2E('search opens a Bible passage with its category subtitle', (
    tester,
  ) async {
    await _pumpFreshApp(tester);

    final searchInput = find.byType(EditableText).first;
    await tester.tap(searchInput);
    await tester.enterText(searchInput, 'john 3');
    await tester.pump(const Duration(milliseconds: 250));

    final suggestion = find.text('John 3').first;
    await _pumpUntilFound(tester, suggestion);
    await tester.tap(suggestion);

    await _pumpUntilFound(tester, find.byType(ReadingView));
    await _pumpUntilFound(tester, find.text('GOSPEL'));

    expect(
      find.descendant(
        of: find.byType(ChapterHeader),
        matching: find.text('GOSPEL'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ChapterHeader),
        matching: find.text('John 3 BAB'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _referenceChip(), matching: find.text('John 3')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testE2E(
    'full-screen reference selector shows split divisions, book icons, Top in Default, and category subtitles',
    (tester) async {
      await _pumpFreshApp(tester);

      // Navigate to Psalms 23 via the full-screen reference selector.
      await _openReferenceSelector(tester);

      final selector = find.byType(ReferenceSelector);
      if (_isMobileSelector(tester)) {
        expect(find.byType(MobileBrowserBar), findsOneWidget);
        expect(find.text('Law'), findsOneWidget);
        await tester.ensureVisible(
          find.descendant(of: selector, matching: find.text('Major Prophets')),
        );
        expect(find.text('Major Prophets'), findsOneWidget);
        await tester.ensureVisible(
          find.descendant(of: selector, matching: find.text('Minor Prophets')),
        );
        expect(find.text('Minor Prophets'), findsOneWidget);
      } else {
        expect(find.byType(DesktopReferenceSelector), findsOneWidget);
        expect(find.byType(BrowserBar), findsOneWidget);
        expect(find.text('Old Testament'), findsOneWidget);
        expect(find.text('New Testament'), findsOneWidget);
        expect(find.text('Major Prophets'), findsOneWidget);
        expect(find.text('Minor Prophets'), findsOneWidget);
        expect(find.text('Pauline Epistles'), findsOneWidget);
        expect(find.text('General Epistles'), findsOneWidget);
        expect(find.textContaining('Pick a specific verse'), findsNothing);
      }

      await _pickChapterInSelector(
        tester,
        bookName: 'Psalms',
        chapter: 23,
        newTestament: false,
      );
      await _pumpUntilFound(tester, find.text('POETRY & WISDOM'));
      expect(
        find.descendant(
          of: find.byType(ChapterHeader),
          matching: find.text('POETRY & WISDOM'),
        ),
        findsOneWidget,
      );

      // Navigate to Romans 8 and verify Pauline Epistle subtitle + divisions.
      await _openReferenceSelector(tester);
      if (_isMobileSelector(tester)) {
        await tester.tap(
          find.descendant(of: selector, matching: find.text('New Testament')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Gospels & Acts'), findsOneWidget);
        await tester.ensureVisible(
          find.descendant(
            of: selector,
            matching: find.text('Pauline Epistles'),
          ),
        );
        expect(find.text('Pauline Epistles'), findsOneWidget);
        await tester.ensureVisible(
          find.descendant(
            of: selector,
            matching: find.text('General Epistles'),
          ),
        );
        expect(find.text('General Epistles'), findsOneWidget);
      }

      await _pickChapterInSelector(
        tester,
        bookName: 'Romans',
        chapter: 8,
        newTestament: true,
      );
      await _pumpUntilFound(tester, find.text('PAULINE EPISTLE'));
      expect(
        find.descendant(
          of: find.byType(ChapterHeader),
          matching: find.text('PAULINE EPISTLE'),
        ),
        findsOneWidget,
      );

      // On desktop split layout, re-open selector and confirm "Top in Default"
      // reflects previously visited passages.
      if (find.byType(BrowserBar).evaluate().isNotEmpty) {
        await _openReferenceSelector(tester);
        expect(find.text('Top in Default'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testE2E(
    'reference selector drills into verse matrix with live preview and opens chosen verse',
    (tester) async {
      await _pumpFreshApp(tester);
      await _openReferenceSelector(tester);

      final selector = find.byType(ReferenceSelector);
      if (_isMobileSelector(tester)) {
        await tester.tap(
          find.descendant(of: selector, matching: find.text('New Testament')),
        );
        await tester.pumpAndSettle();

        final john = find
            .descendant(of: selector, matching: find.text('John'))
            .first;
        await tester.ensureVisible(john);
        await tester.tap(john);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pick verse'));
        await tester.pumpAndSettle();

        final ch3 = find
            .descendant(of: selector, matching: find.text('3'))
            .first;
        await tester.ensureVisible(ch3);
        await tester.tap(ch3);
        await tester.pumpAndSettle();
      } else {
        final john = find
            .descendant(of: selector, matching: find.text('John'))
            .first;
        await tester.ensureVisible(john);
        await tester.tap(john);
        await tester.pumpAndSettle();

        final ch3 = find
            .descendant(of: selector, matching: find.text('3'))
            .first;
        await tester.ensureVisible(ch3);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.tap(ch3);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
      }

      await _pumpUntilFound(tester, find.text('Open John 3:1'));

      final v16 = find
          .descendant(of: selector, matching: find.text('16'))
          .first;
      await tester.ensureVisible(v16);
      await tester.tap(v16);
      await tester.pumpAndSettle();

      expect(find.text('Open John 3:16'), findsOneWidget);
      await _pumpUntilFound(
        tester,
        find.textContaining('the world that He gave'),
      );

      await tester.tap(find.text('Open John 3:16'));
      await _pumpUntilGone(tester, selector);
      await _pumpUntilFound(tester, find.text('GOSPEL'));
      expect(tester.takeException(), isNull);
    },
  );

  testE2E(
    'favourites, chapter stepping, history back, and theme toggle work end-to-end',
    (tester) async {
      await _pumpFreshApp(tester);

      // Open Genesis 1 via selector and check Law subtitle.
      await _openReferenceSelector(tester);
      await _pickChapterInSelector(
        tester,
        bookName: 'Genesis',
        chapter: 1,
        newTestament: false,
      );
      await _pumpUntilFound(tester, find.text('LAW'));
      expect(
        find.descendant(
          of: find.byType(ChapterHeader),
          matching: find.text('Genesis 1 BAB'),
        ),
        findsOneWidget,
      );

      // Toggle chapter favourite on and verify tooltip flips.
      await tester.tap(find.byTooltip('Favourite this chapter'));
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('Remove this chapter from favourites'),
        findsOneWidget,
      );

      // Step forward to Genesis 2.
      await tester.tap(find.byTooltip('Next chapter'));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byType(ChapterHeader),
          matching: find.text('Genesis 2 BAB'),
        ),
      );

      // Go back via toolbar Back button (or mobile overflow menu).
      if (find.byTooltip('Back').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Back'));
      } else {
        await tester.tap(find.byTooltip('More controls'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Back'));
      }
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byType(ChapterHeader),
          matching: find.text('Genesis 1 BAB'),
        ),
      );

      // Cycle theme to dark and back to light.
      if (find.byTooltip('Switch to dark theme').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('Switch to dark theme'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Follow the system theme'), findsOneWidget);
      } else {
        await tester.tap(find.byTooltip('More controls'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Theme'));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    },
  );

  testE2E('Hive-backed production startup boots cleanly', (tester) async {
    await Hive.initFlutter();
    final libraryStore = HiveStudyLibraryStore();
    final initialLibrary = await libraryStore.load() ?? buildDefaultLibrary();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          studyLibraryProvider.overrideWithValue(initialLibrary),
          studyLibraryStoreProvider.overrideWithValue(libraryStore),
          favouritesStoreProvider.overrideWithValue(HiveFavouritesStore()),
          spaceRecordsStoreProvider.overrideWithValue(HiveSpaceRecordsStore()),
          userPrefsStoreProvider.overrideWithValue(HiveUserPrefsStore()),
        ],
        child: const BowserApp(),
      ),
    );
    await _pumpUntilFound(tester, _referenceChip());
    expect(tester.takeException(), isNull);
  });
}
