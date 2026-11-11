import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/reading_view.dart';
import 'package:bowser/ui/widgets/icons/study_space_icon.dart';
import 'package:bowser/ui/widgets/shortcut_hint.dart';
import 'package:bowser/ui/widgets/icons/asset_icon.dart';
import 'package:bowser/ui/sidebar/study_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake database answers every translation id, so widget tests exercise
/// the UI against the same mock catalog the preview shipped with — no
/// database files, no platform channels.
ProviderScope _scope() => ProviderScope(
  overrides: [
    bibleDbForProvider.overrideWith(
      (ref, resourceId) async => const FakeBibleDB(),
    ),
  ],
  child: const BowserApp(),
);

void main() {
  testWidgets('desktop sidebar toggles and keeps its state across resizing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(StudySidebar)).width, 240);
    final sidebarIcon = tester.widget<AssetIcon>(
      find.descendant(
        of: find.byTooltip('Hide sidebar'),
        matching: find.byType(AssetIcon),
      ),
    );
    expect(sidebarIcon.asset, 'assets/icons/sidebar.svg');
    await tester.tap(find.text('Psalm 23').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hide sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsNothing);
    expect(find.textContaining('my shepherd'), findsOneWidget);
    expect(find.byTooltip('Show sidebar'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open study panel'));
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsOneWidget);
    await tester.tap(find.byTooltip('Close study panel'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsNothing);
    await tester.tap(find.byTooltip('Show sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsOneWidget);
    expect(find.textContaining('my shepherd'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'desktop hints and dropdown appear without covering the selector',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      expect(find.byType(ShortcutHint), findsNWidgets(2));
      final selector = find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuButton<String> &&
            widget.tooltip == 'Bible translation',
      );
      final selectorBottom = tester.getBottomLeft(selector).dy;
      await tester.tap(selector);
      await tester.pumpAndSettle();
      final menuItem = find.widgetWithText(
        PopupMenuItem<String>,
        'King James Version',
      );
      expect(tester.getTopLeft(menuItem).dy, greaterThan(selectorBottom));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('opens the quiet reading shell and switches fixture tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    expect(find.textContaining('was with God'), findsOneWidget);
    // The reading page attributes its text to the translation's own
    // metadata (title + license), not a hardcoded line. Scoped to the
    // reading view: the toolbar's selector shows the same title.
    expect(
      find.descendant(
        of: find.byType(ReadingView),
        matching: find.text('King James Version'),
      ),
      findsOneWidget,
    );
    expect(find.text('Public domain'), findsOneWidget);
    expect(find.byType(StudySpaceIcon), findsOneWidget);
    final searchText = tester.element(
      find.text('Go to a passage or search your books'),
    );
    expect(DefaultTextStyle.of(searchText).style.fontFamily, 'Chrome');
    await tester.tap(find.text('Psalm 23').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('my shepherd'), findsOneWidget);
    await tester.tap(find.text('John 1').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('was with God'), findsOneWidget);
    await tester.tap(find.text('Matthew Henry'));
    await tester.pumpAndSettle();
    expect(find.text('The eternal Word'), findsOneWidget);
    // Commentary passages span verses, so the verse slot shows their range.
    expect(find.text('1–2'), findsNWidgets(2));
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4–5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new tab hides bottom search and opens a passage via search', (
    tester,
  ) async {
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();
    expect(find.text('Go to a passage or search your books'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'genesis 1');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Let there be light'), findsOneWidget);
  });

  testWidgets('search opens chapters, records history and shows counts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();

    // Chapter completions appear inline below the field, number prefixes
    // included.
    await tester.enterText(find.byType(TextField), 'genesis 2');
    await tester.pumpAndSettle();
    expect(find.text('Genesis 2'), findsOneWidget);
    expect(find.text('Genesis 20'), findsOneWidget);

    // Enter opens the highlighted row; an unloaded chapter is honest about it.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('not loaded in this preview'), findsOneWidget);
    expect(
      find.text('GENESIS'),
      findsOneWidget,
      reason: 'placeholder subtitle renders as an uppercase eyebrow',
    );

    // The search landed in history at chapter granularity, surfacing as an
    // inline recents row on the new-tab page.
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();
    // Twice: the sidebar tab the search opened, and the recents row.
    expect(find.text('Genesis 2'), findsNWidgets(2));
    expect(find.text('1 search'), findsOneWidget);

    // A verse-level repeat folds into the same chapter entry.
    await tester.enterText(find.byType(TextField), 'genesis 2:3');
    await tester.pumpAndSettle();
    expect(find.text('Genesis 2:3'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();
    expect(find.text('Genesis 2'), findsNWidgets(2));
    expect(find.text('2 searches'), findsOneWidget);
  });

  testWidgets('short prefixes show every matching book with a chapter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'jo');
    await tester.pumpAndSettle();
    // No bare book rows: every match surfaces through its chapter rows.
    // 'John 1' appears twice — the seeded sidebar tab and the menu row.
    expect(find.text('John 1'), findsNWidgets(2));
    expect(find.text('Job 1'), findsOneWidget);
    expect(find.text('Joel 1'), findsOneWidget);
    expect(find.text('Joshua 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clicking a suggestion row opens it, not just Enter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'gen 1');
    await tester.pumpAndSettle();
    expect(find.text('Genesis 10'), findsOneWidget);
    // A plain tap suffices: the results are inline in the page and never
    // unmount under the pointer when the field unfocuses.
    await tester.tap(find.text('Genesis 10'));
    await tester.pumpAndSettle();
    // Genesis 10 is valid but unloaded: the honest placeholder page opens.
    expect(find.textContaining('not loaded in this preview'), findsOneWidget);
  });

  testWidgets('the reading search field opens the new-tab page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    // The reading page's bottom field is an inert trigger, not a live field.
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Go to a passage or search your books'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.textContaining('Try John 1:1'), findsOneWidget);

    // Opening a passage from there returns to reading.
    await tester.enterText(find.byType(TextField), 'psalm 23');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('my shepherd'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bad spellings never open a tab', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'generis');
    await tester.pumpAndSettle();
    expect(find.text('No matching book'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    // Still on the new-tab state: nothing opened, nothing recorded.
    expect(find.textContaining('Try John 1:1'), findsOneWidget);
    expect(find.text('RECENT SEARCHES'), findsNothing);

    await tester.enterText(find.byType(TextField), 'genesis 51');
    await tester.pumpAndSettle();
    expect(find.text('Genesis has 50 chapters'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('RECENT SEARCHES'), findsNothing);
  });

  testWidgets('settings theme and study-space previews work', (tester) async {
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch to dark theme'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.byTooltip('Switch study space'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Psalms & prayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('my shepherd'), findsOneWidget);
    expect(find.text('Matthew Henry'), findsNothing);
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(700, 700),
    const Size(1024, 768),
  ]) {
    testWidgets('fits ${size.width} wide reading and new-tab states', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (size.width <= 700) expect(find.byType(ShortcutHint), findsNothing);
      if (size.width <= 700) {
        expect(find.text('Pinned'), findsNothing);
        await tester.tap(find.byTooltip('Open study panel'));
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(Drawer)).width, size.width);
      }
      await tester.tap(find.text('New tab'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'mobile panel selects tabs and spaces, and supports close and Escape',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_scope());
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsNothing);
      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsOneWidget);
      expect(find.byType(ShortcutHint), findsNothing);
      await tester.tap(find.text('Psalm 23'));
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsNothing);
      expect(find.textContaining('my shepherd'), findsOneWidget);

      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch study space'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beginnings'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Let there be light'), findsOneWidget);
      expect(find.text('Pinned'), findsNothing);

      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close study panel'));
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsNothing);

      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsNothing);
      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('resizing an open mobile panel restores the desktop sidebar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open study panel'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1100, 844);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Open study panel'), findsNothing);
    expect(find.text('Pinned'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsNothing);
    await tester.tap(find.byTooltip('Open study panel'));
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
