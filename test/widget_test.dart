import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/widgets/preview_search.dart';
import 'package:bowser/ui/widgets/icons/study_space_icon.dart';
import 'package:bowser/ui/widgets/shortcut_hint.dart';
import 'package:bowser/ui/widgets/icons/asset_icon.dart';
import 'package:bowser/ui/sidebar/study_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('desktop sidebar toggles and keeps its state across resizing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const ProviderScope(child: BowserApp()));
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
    expect(find.text('A Psalm of David'), findsOneWidget);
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
    expect(find.text('A Psalm of David'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'desktop hints and dropdown appear without covering the selector',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const ProviderScope(child: BowserApp()));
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
    await tester.pumpWidget(const ProviderScope(child: BowserApp()));
    expect(find.text('The Word made flesh'), findsOneWidget);
    expect(find.byType(StudySpaceIcon), findsOneWidget);
    final search = tester.widget<TextButton>(
      find.descendant(
        of: find.byType(PreviewSearch),
        matching: find.byType(TextButton),
      ),
    );
    expect(search.style!.side!.resolve({})!.width, 1);
    final searchText = tester.element(
      find.text('Go to a passage or search your books'),
    );
    expect(DefaultTextStyle.of(searchText).style.fontFamily, 'Chrome');
    await tester.tap(find.text('Psalm 23').first);
    await tester.pumpAndSettle();
    expect(find.text('A Psalm of David'), findsOneWidget);
    await tester.tap(find.text('John 1').first);
    await tester.pumpAndSettle();
    expect(find.text('The Word made flesh'), findsOneWidget);
    await tester.tap(find.text('Matthew Henry'));
    await tester.pumpAndSettle();
    expect(find.text('The eternal Word'), findsOneWidget);
    // Commentary passages span verses, so the verse slot shows their range.
    expect(find.text('1–2'), findsNWidgets(2));
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4–5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new tab hides bottom search and opens a sample passage', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: BowserApp()));
    await tester.tap(find.text('New tab'));
    await tester.pumpAndSettle();
    expect(find.text('Go to a passage or search your books'), findsOneWidget);
    expect(find.text('REFERENCE'), findsOneWidget);
    await tester.tap(find.text('Genesis 1').last);
    await tester.pumpAndSettle();
    expect(find.text('The beginning'), findsOneWidget);
  });

  testWidgets('settings theme and study-space previews work', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BowserApp()));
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
    expect(find.text('A Psalm of David'), findsOneWidget);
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
      await tester.pumpWidget(const ProviderScope(child: BowserApp()));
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
      await tester.pumpWidget(const ProviderScope(child: BowserApp()));
      expect(find.text('Pinned'), findsNothing);
      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsOneWidget);
      expect(find.byType(ShortcutHint), findsNothing);
      await tester.tap(find.text('Psalm 23'));
      await tester.pumpAndSettle();
      expect(find.text('Pinned'), findsNothing);
      expect(find.text('A Psalm of David'), findsOneWidget);

      await tester.tap(find.byTooltip('Open study panel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch study space'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beginnings'));
      await tester.pumpAndSettle();
      expect(find.text('The beginning'), findsOneWidget);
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
    await tester.pumpWidget(const ProviderScope(child: BowserApp()));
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
