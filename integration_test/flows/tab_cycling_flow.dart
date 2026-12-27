import 'package:bowser/ui/new_tab_view.dart';
import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/e2e_harness.dart';

Future<void> _searchAndOpenPassage(
  WidgetTester tester, {
  required String query,
  required String suggestionLabel,
  required String expectedHeader,
}) async {
  await pumpUntilFound(tester, find.byType(NewTabView));
  final searchInput = find.byType(EditableText).first;
  await tester.tap(searchInput);
  await tester.enterText(searchInput, query);
  await tester.pump(const Duration(milliseconds: 250));

  final suggestion = find.text(suggestionLabel).first;
  await pumpUntilFound(tester, suggestion);
  await tester.tap(suggestion);

  await pumpUntilFound(
    tester,
    find.descendant(
      of: find.byType(ChapterHeader),
      matching: find.text(expectedHeader),
    ),
  );
}

void registerTabCyclingFlows(E2ETestRegistrar testE2E) {
  group('tab cycling', () {
    testE2E(
      'Ctrl+Tab cycles by recency with new-tab in stack and close follows MRU order',
      (tester) async {
        await pumpFreshApp(tester);

        // Open John 1 from the new-tab page -> MRU: [John 1, new-tab].
        await _searchAndOpenPassage(
          tester,
          query: 'john 1',
          suggestionLabel: 'John 1',
          expectedHeader: 'John 1 BAB',
        );

        // Open a new tab via Cmd+T -> MRU: [new-tab, John 1].
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await pumpUntilFound(tester, find.byType(NewTabView));

        // Open Psalms 23 -> MRU: [Psalms 23, new-tab, John 1].
        await _searchAndOpenPassage(
          tester,
          query: 'psalm 23',
          suggestionLabel: 'Psalms 23',
          expectedHeader: 'Psalms 23 BAB',
        );

        // Hold Ctrl and step through MRU without reshuffling:
        // Psalms 23 -> new-tab -> John 1 -> (Shift+Tab) new-tab -> (Tab) John 1.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await pumpUntilFound(tester, find.byType(NewTabView));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await pumpUntilFound(
          tester,
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('John 1 BAB'),
          ),
        );

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await pumpUntilFound(tester, find.byType(NewTabView));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await pumpUntilFound(
          tester,
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('John 1 BAB'),
          ),
        );

        // Release Ctrl to commit John 1 to top -> MRU: [John 1, Psalms 23, new-tab].
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();

        // A fresh Ctrl+Tab jumps straight to Psalms 23 -> MRU: [Psalms 23, John 1, new-tab].
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await pumpUntilFound(
          tester,
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('Psalms 23 BAB'),
          ),
        );

        // Cmd+W closes Psalms 23 and focuses the previous MRU entry (John 1).
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await pumpUntilFound(
          tester,
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('John 1 BAB'),
          ),
        );

        // Open Genesis 1 from the new-tab page -> MRU: [Genesis 1, new-tab, John 1].
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await _searchAndOpenPassage(
          tester,
          query: 'genesis 1',
          suggestionLabel: 'Genesis 1',
          expectedHeader: 'Genesis 1 BAB',
        );

        // Closing Genesis 1 returns to the new-tab page (its previous MRU entry).
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await pumpUntilFound(tester, find.byType(NewTabView));

        expect(tester.takeException(), isNull);
      },
    );
  });
}
