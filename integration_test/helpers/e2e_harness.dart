import 'package:bowser/data/fixtures.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/new_tab_view.dart';
import 'package:bowser/ui/reference_selector/mobile_reference_selector.dart';
import 'package:bowser/ui/reference_selector/reference_selector.dart';
import 'package:bowser/ui/widgets/icons/book_icon.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Registers a single E2E test wrapped with platform-semantics cleanup.
typedef E2ETestRegistrar = void Function(
  String description,
  Future<void> Function(WidgetTester tester) body,
);

/// Initializes [IntegrationTestWidgetsFlutterBinding], structured log reporting
/// for cloud simulator runs, and iOS remote-accessibility semantics handling.
/// Returns the [E2ETestRegistrar] each flow module uses to register tests.
E2ETestRegistrar initE2EHarness() {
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

  return (description, body) {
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
  };
}

/// Pumps frames until [finder] matches at least one widget, or throws after
/// [timeout]. Real-device SQLite install and async providers run on real wall
/// time rather than fake async, so polling avoids flaky fixed sleeps.
Future<void> pumpUntilFound(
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
Future<void> pumpUntilGone(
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
Future<void> pumpFreshApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        studyLibraryProvider.overrideWithValue(buildDefaultLibrary()),
      ],
      child: const BowserApp(),
    ),
  );
  await pumpUntilFound(tester, find.byType(NewTabView));
}

Finder referenceChip() => find.byKey(const ValueKey('browser-reference-chip'));

Future<void> openReferenceSelector(WidgetTester tester) async {
  await pumpUntilFound(tester, referenceChip());
  await tester.tap(referenceChip());
  await pumpUntilFound(tester, find.byType(ReferenceSelector));
  // Wait for the bundled bookshelf to finish loading from SQLite.
  await pumpUntilFound(
    tester,
    find.descendant(
      of: find.byType(ReferenceSelector),
      matching: find.byType(BookIcon),
    ),
  );
}

bool isMobileSelector(WidgetTester tester) =>
    find.byType(MobileReferenceSelector).evaluate().isNotEmpty;

/// Selects a book and opens [chapter] from an already-open [ReferenceSelector],
/// handling both mobile 3-step and desktop split layouts.
Future<void> pickChapterInSelector(
  WidgetTester tester, {
  required String bookName,
  required int chapter,
  required bool newTestament,
}) async {
  final selector = find.byType(ReferenceSelector);
  if (isMobileSelector(tester)) {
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
  await pumpUntilGone(tester, selector);
}
