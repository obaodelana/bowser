import 'dart:convert';

import 'package:bowser/models/page_store.dart';
import 'package:bowser/models/passage.dart';
import 'package:bowser/models/tab.dart';
import 'package:bowser/models/tab_page.dart';
import 'package:bowser/state/shell_state.dart';
import 'package:bowser/ui/config/theme.dart';
import 'package:bowser/ui/widgets/icons/book_icon.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every book in eng.json resolves to a sculpted SVG asset and genre',
    () async {
      final raw = await rootBundle.loadString('assets/book-names/eng.json');
      final books =
          (jsonDecode(raw) as Map<String, dynamic>)['books']
              as Map<String, dynamic>;

      for (final bookId in books.keys) {
        expect(bookIconIds, contains(bookId));
        expect(bookGenreFor(bookId), isNot(BookGenre.fallback));
        final asset = bookIconAsset(bookId);
        expect(asset, 'assets/icons/books/$bookId.svg');
        final svg = await rootBundle.loadString(asset);
        expect(svg, contains('<svg'));
        expect(svg, contains('fill="currentColor"'));
      }
    },
  );

  test('unknown books and non-bible kinds fall back to _fallback.svg and fallback genre', () async {
    expect(bookIconAsset(null), 'assets/icons/books/_fallback.svg');
    expect(bookIconAsset('unknown_book'), 'assets/icons/books/_fallback.svg');
    expect(
      bookIconAsset('john', kind: StudyTabKind.commentary),
      'assets/icons/books/_fallback.svg',
    );
    expect(
      bookIconAsset(null, kind: StudyTabKind.notes),
      'assets/icons/books/_fallback.svg',
    );
    expect(bookGenreFor(null), BookGenre.fallback);
    expect(bookGenreFor('unknown_book'), BookGenre.fallback);
    expect(
      bookGenreFor('john', kind: StudyTabKind.commentary),
      BookGenre.fallback,
    );
    final svg = await rootBundle.loadString('assets/icons/books/_fallback.svg');
    expect(svg, contains('<svg'));
    expect(svg, contains('fill="currentColor"'));
  });

  test(
    'BookIcon.resolveColor maps canonical genres to quiet palette accents',
    () {
      for (final dark in [false, true]) {
        final scheme = quietColorScheme(dark);
        expect(
          BookIcon.resolveColor(scheme, bookId: 'gen', selected: true),
          scheme.genreLaw,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'josh', selected: true),
          scheme.genreHistory,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'ps', selected: true),
          scheme.genrePoetry,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'isa', selected: true),
          scheme.genreProphets,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'matt', selected: true),
          scheme.genreGospels,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'rom', selected: true),
          scheme.genreEpistles,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'rev', selected: true),
          scheme.genreApocalyptic,
        );
        expect(
          BookIcon.resolveColor(scheme, bookId: 'tob', selected: true),
          scheme.genreDeuterocanon,
        );
        // Unselected Bible tabs soften the genre accent.
        expect(
          BookIcon.resolveColor(scheme, bookId: 'matt', selected: false),
          scheme.genreGospels.withValues(alpha: 0.72),
        );
        // Fallback tabs use foreground / mutedForeground.
        expect(
          BookIcon.resolveColor(
            scheme,
            bookId: 'john',
            kind: StudyTabKind.commentary,
            selected: true,
          ),
          scheme.foreground,
        );
        expect(
          BookIcon.resolveColor(
            scheme,
            bookId: 'john',
            kind: StudyTabKind.commentary,
            selected: false,
          ),
          scheme.mutedForeground,
        );
      }
    },
  );

  test('tabExcerptProvider resolves verse excerpts by anchor', () async {
    final store = _CountingPageStore();
    final container = ProviderContainer(
      overrides: [pageStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    const chapterAnchor = StudyTab(
      title: 'John 1 KJV',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'john', chapter: 1),
    );
    const verseAnchor = StudyTab(
      title: 'John 1 KJV',
      kind: StudyTabKind.bible,
      resourceId: 'kjv',
      location: Location(bookId: 'john', chapter: 1, verse: 3),
    );
    const markedAnchor = StudyTab(
      title: 'John 3 BAB',
      kind: StudyTabKind.bible,
      resourceId: 'bab',
      location: Location(bookId: 'john', chapter: 3, verse: 4),
    );

    // A chapter-anchored tab shows the first passage of the chapter.
    expect(
      await container.read(tabExcerptProvider(chapterAnchor).future),
      'In the beginning was the Word.',
    );
    // A verse-anchored tab resolves that specific verse.
    expect(
      await container.read(tabExcerptProvider(verseAnchor).future),
      'All things were made by him.',
    );
    // BAB markup and attached notes are stripped from the sidebar excerpt.
    expect(
      await container.read(tabExcerptProvider(markedAnchor).future),
      'For God {Theos} so loved.',
    );
    expect(store.calls, 3);
  });

  testWidgets('all 82 book icons render cleanly via flutter_svg', (
    tester,
  ) async {
    final ids = [...bookIconIds, null];
    await tester.pumpWidget(
      ShadApp(
        theme: shadTheme(false),
        home: Scaffold(
          body: Wrap(
            children: [
              for (final id in ids) BookIcon(bookId: id, selected: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

final class _CountingPageStore implements PageStore {
  int calls = 0;

  @override
  Future<TabPage?> pageFor(StudyTab tab) async {
    calls++;
    return TabPage(
      title: tab.title,
      passages: const [
        Passage(start: 1, end: 1, text: 'In the beginning was the Word.'),
        Passage(start: 3, end: 3, text: 'All things were made by him.'),
        Passage(
          start: 4,
          end: 4,
          text:
              '<p/><J>For God </J><ann>{Theos}</ann><J> so loved.</J>'
              '<sup>e</sup><br/><note>e Or only begotten.</note>',
        ),
      ],
    );
  }
}
