import 'package:bowser/data/fake_bible_db.dart';
import 'package:bowser/data/fake_search_index.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/bowser_app.dart';
import 'package:bowser/ui/sidebar/study_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// The fake database answers every translation id, so the widget tests
/// exercise the shell against the same mock catalog the preview ships with.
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

/// The field inside the open dialog — the page's own search field is still
/// in the tree behind it.
Finder _dialogField() => find.descendant(
  of: find.byType(ShadDialog),
  matching: find.byType(EditableText),
);

Future<void> _openSwitcher(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Switch study space'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a study space is created from the switcher', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _openSwitcher(tester);
    expect(find.widgetWithText(ShadButton, 'New study space'), findsOneWidget);

    await tester.tap(find.widgetWithText(ShadButton, 'New study space'));
    await tester.pumpAndSettle();
    expect(find.byType(ShadDialog), findsOneWidget);
    expect(find.text('New study space'), findsWidgets);

    // A blank name is not a name: the confirmation stays out of reach.
    expect(
      tester
          .widget<ShadButton>(find.widgetWithText(ShadButton, 'Create'))
          .onPressed,
      isNull,
    );

    await tester.enterText(_dialogField(), 'Sermon on the Mount');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Create'));
    await tester.pumpAndSettle();

    // The space exists, it is in view (in both the sidebar switcher and the
    // new-tab header dropdown), and it starts empty.
    expect(find.byType(ShadDialog), findsNothing);
    expect(find.text('Sermon on the Mount'), findsNWidgets(2));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StudySidebar)),
    );
    final library = container.read(studySessionProvider);
    expect(library.spaces, hasLength(2));
    expect(library.space.name, 'Sermon on the Mount');
    expect(library.space.tabs, isEmpty);
  });

  testWidgets('the new space is entered and holds its own tabs', (
    tester,
  ) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _openSwitcher(tester);
    await tester.tap(find.widgetWithText(ShadButton, 'New study space'));
    await tester.pumpAndSettle();
    await tester.enterText(_dialogField(), 'Theology');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Create'));
    await tester.pumpAndSettle();

    // The switcher and new-tab header name the space in view.
    expect(find.text('Theology'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a study space is renamed', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _openSwitcher(tester);
    await tester.tap(find.byTooltip('Space actions for Default'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);

    await tester.tap(find.widgetWithText(ShadButton, 'Rename'));
    await tester.pumpAndSettle();
    expect(find.byType(ShadDialog), findsOneWidget);

    await tester.enterText(_dialogField(), '  Plain name  ');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.byType(ShadDialog), findsNothing);
    expect(find.text('Plain name'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a study space is deleted, after a confirmation', (tester) async {
    _desktop(tester);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await _openSwitcher(tester);
    await tester.tap(find.widgetWithText(ShadButton, 'New study space'));
    await tester.pumpAndSettle();
    await tester.enterText(_dialogField(), 'Theology');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Create'));
    await tester.pumpAndSettle();

    // The new space is in view; delete it.
    await _openSwitcher(tester);
    await tester.tap(find.byTooltip('Space actions for Theology'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete study space?'), findsOneWidget);

    // Backing out keeps the space.
    await tester.tap(find.widgetWithText(ShadButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete study space?'), findsNothing);

    await _openSwitcher(tester);
    await tester.tap(find.byTooltip('Space actions for Theology'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(ShadDialog), findsNothing);
    expect(find.text('Theology'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the mobile panel creates a space too', (tester) async {
    _desktop(tester, width: 390, height: 844);
    await tester.pumpWidget(_scope());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open study panel'));
    await tester.pumpAndSettle();
    expect(find.byType(StudySidebar), findsOneWidget);

    await _openSwitcher(tester);
    await tester.tap(find.widgetWithText(ShadButton, 'New study space'));
    await tester.pumpAndSettle();
    await tester.enterText(_dialogField(), 'From the phone');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ShadButton, 'Create'));
    await tester.pumpAndSettle();

    // The sheet closes on the way, the way it does for any navigation.
    expect(find.byType(ShadSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
