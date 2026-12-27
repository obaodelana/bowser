import 'package:bowser/ui/reader/chapter_header.dart';
import 'package:bowser/ui/reading_view.dart';
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/e2e_harness.dart';

void registerSearchFlows(E2ETestRegistrar testE2E) {
  group('search', () {
    testE2E('search opens a Bible passage with its category subtitle', (
      tester,
    ) async {
      await pumpFreshApp(tester);

      final searchInput = find.byType(EditableText).first;
      await tester.tap(searchInput);
      await tester.enterText(searchInput, 'john 3');
      await tester.pump(const Duration(milliseconds: 250));

      final suggestion = find.text('John 3').first;
      await pumpUntilFound(tester, suggestion);
      await tester.tap(suggestion);

      await pumpUntilFound(tester, find.byType(ReadingView));
      await pumpUntilFound(tester, find.text('GOSPEL'));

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
        find.descendant(of: referenceChip(), matching: find.text('John 3')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
