import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/e2e_harness.dart';

void registerReadingChromeFlows(E2ETestRegistrar testE2E) {
  group('reading chrome', () {
    testE2E(
      'favourites, chapter stepping, history back, and theme toggle work end-to-end',
      (tester) async {
        await pumpFreshApp(tester);

        // Open Genesis 1 via selector and check Law subtitle.
        await openReferenceSelector(tester);
        await pickChapterInSelector(
          tester,
          bookName: 'Genesis',
          chapter: 1,
          newTestament: false,
        );
        await pumpUntilFound(tester, find.text('LAW'));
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
        await pumpUntilFound(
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
        await pumpUntilFound(
          tester,
          find.descendant(
            of: find.byType(ChapterHeader),
            matching: find.text('Genesis 1 BAB'),
          ),
        );

        // Cycle theme to dark and confirm tooltip/control stays responsive.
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
  });
}
