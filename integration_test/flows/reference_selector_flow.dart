import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:bowser/ui/reference_selector/desktop_reference_selector.dart';
import 'package:bowser/ui/reference_selector/reference_selector.dart';
import 'package:bowser/ui/toolbar/browser_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/e2e_harness.dart';

void registerReferenceSelectorFlows(E2ETestRegistrar testE2E) {
  group('reference selector', () {
    testE2E(
      'full-screen reference selector shows split divisions, book icons, Top in Default, and category subtitles',
      (tester) async {
        await pumpFreshApp(tester);

        // Navigate to Psalms 23 via the full-screen reference selector.
        await openReferenceSelector(tester);

        final selector = find.byType(ReferenceSelector);
        if (isMobileSelector(tester)) {
          expect(
            find.byType(MobileBrowserBar).evaluate().isNotEmpty ||
                find.byType(BrowserBar).evaluate().isNotEmpty,
            isTrue,
          );
          expect(find.text('Law'), findsOneWidget);
          await tester.ensureVisible(
            find.descendant(
              of: selector,
              matching: find.text('Major Prophets'),
            ),
          );
          expect(find.text('Major Prophets'), findsOneWidget);
          await tester.ensureVisible(
            find.descendant(
              of: selector,
              matching: find.text('Minor Prophets'),
            ),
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

        await pickChapterInSelector(
          tester,
          bookName: 'Psalms',
          chapter: 23,
          newTestament: false,
        );
        await pumpUntilFound(tester, find.text('POETRY & WISDOM'));
        expect(
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('POETRY & WISDOM'),
          ),
          findsOneWidget,
        );

        // Navigate to Romans 8 and verify Pauline Epistle subtitle + divisions.
        await openReferenceSelector(tester);
        if (isMobileSelector(tester)) {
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

        await pickChapterInSelector(
          tester,
          bookName: 'Romans',
          chapter: 8,
          newTestament: true,
        );
        await pumpUntilFound(tester, find.text('PAULINE EPISTLE'));
        expect(
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('PAULINE EPISTLE'),
          ),
          findsOneWidget,
        );

        // On desktop split layout, re-open selector and confirm "Top in Default"
        // reflects previously visited passages.
        await openReferenceSelector(tester);
        if (!isMobileSelector(tester)) {
          expect(find.text('Top in Default'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );

    testE2E(
      'reference selector drills into verse matrix with live preview and opens chosen verse',
      (tester) async {
        await pumpFreshApp(tester);
        await openReferenceSelector(tester);

        final selector = find.byType(ReferenceSelector);
        if (isMobileSelector(tester)) {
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

        await pumpUntilFound(tester, find.text('Open John 3:1'));

        final v16 = find
            .descendant(of: selector, matching: find.text('16'))
            .first;
        await tester.ensureVisible(v16);
        await tester.tap(v16);
        await tester.pumpAndSettle();

        expect(find.text('Open John 3:16'), findsOneWidget);
        await pumpUntilFound(
          tester,
          find.textContaining('the world that He gave'),
        );

        await tester.tap(find.text('Open John 3:16'));
        await pumpUntilGone(tester, selector);
        await pumpUntilFound(tester, find.text('GOSPEL'));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
