# Bowser

A Flutter web visual shell for the **Quiet reading** direction in `docs/design/`
and `DESIGN.md`.

```sh
flutter pub get
flutter run -d chrome
```

## Preview scope

- Warm light/dark reading surfaces, compact vertical tabs, selectable text,
  and chapter navigation — the reading view's back/forward arrows walk
  chapters within a book, cross into the previous book's last chapter on a
  book's first chapter and the next book's first on a book's last, and grey
  out at the Bible's first and last chapters.
- Favourited chapters: the heart under a chapter saves it at chapter
  granularity, the new-tab page stages favourites in their own section
  below the recent searches, and 'View all' opens the right panel bar.
  The right panel also reads one verse across every installed
  translation when a verse reference is searched. Double-tap verse tools
  are still deferred.
- Real KJV, ASV and BSB text from published canonical sqlite files, and
  explicitly illustrative commentary from the HTML mockups.
- Full-text verse search: queries that do not match a reference complete against
  an on-device FTS5 index (prefix matching, bm25 ranking with a canonical
  book/chapter/verse tiebreak, archaic-KJV normalization so `believeth` answers
  `believe`, naive snippets), grouped under a 'Verses' heading; opening a hit
  navigates to the chapter seated at the verse. The reading view remembers each
  tab's scroll position, so switching tabs away and back keeps your place.
- Fixture tab navigation, in-app back/forward, study-space switching,
  translation switching (KJV/ASV/BSB from the reference-address selector), and
  a settings theme toggle.
- Persistence: tabs, study spaces, search history, favourites and user prefs
  (last chosen translation, theme) are persisted
  via Hive with tailored compaction strategies; reload restores your workspace.
- Responsive full-viewport layout; no design-review controls or fake OS chrome.
- At 700px and below, the sidebar is hidden. A toolbar panel button opens it
  full-screen; selecting a tab/space, Close, Escape, or Back dismisses it. Desktop
  has a collapsible 240px sidebar, toggled with the same always-visible toolbar
  icon. Its collapsed state survives window resizing (not reload). Shortcut hints
  remain desktop-only.

This is not a complete Bible reader. Passage lookup **is** wired: typing a book
name or abbreviation (with optional chapter and verse) in the new-tab search
field completes through a local prefix trie and opens the passage as a study
tab; chapters a translation does not carry open as an honest placeholder page.
A verse reference opens chapter-titled chrome with the view seated at the
verse. The
results render inline in the page — an empty query shows the recent searches
there, and the query itself is stored: returning to the new-tab page restores
the query and its results until the field is cleared. The reading view's
bottom search field opens a popup overlay that mirrors the new-tab page; a
choice made there overrides the active tab (pushed onto its history) instead
of opening a second one. Keyword (non-reference) search offers the top 20
verse hits merged across every installed translation — each source's own
ranked hits round-robined in registry order, every row attributing its
translation. Searches are
recorded in an in-memory chapter-level history
that feeds the completion list. Split
view, reading preferences, tab editing, and study-space creation are not
implemented. Unavailable actions are disabled or explicitly identified as
previews. No backend or account is required.

## Structure

- `lib/data/fixtures.dart`: immutable preview documents and study spaces.
- `lib/data/fake_bible_db.dart` and `book_trie.dart`: the `BibleDB` preview
  implementation (66 books, mock verse bounds, text for shipped chapters) and
  the prefix index the search menu completes through.
- `lib/data/passage_suggester.dart`: the staged search engine (books, chapters,
  verses, history ranking).
- `lib/ui/shell_controller.dart`: small observable preview state.
- `lib/ui/theme.dart`: Quiet reading palette and chrome styling.
- `lib/ui/layout.dart`: shared sidebar, toolbar, page-gutter, and reading-measure dimensions.
- `lib/ui/bowser_app.dart`: app lifecycle and theme selection.
- `lib/ui/reading_shell.dart`: workspace composition and controller wiring.
- `lib/ui/sidebar/`: passage tabs, tab groups, and study-space switcher.
- `lib/ui/toolbar/`: toolbar, reference address, translation, and settings menus.
- `lib/ui/reader/`: chapter header, section headings, and scripture paragraphs.
- `lib/ui/widgets/`: reusable controls (search, icon buttons, shortcut hints).
- `lib/ui/widgets/icons/`: shared SVG widgets (`AssetIcon`, `StudySpaceIcon`).
- `lib/ui/reading_view.dart` and `new_tab_view.dart`: page compositions.

Components accept data and callbacks instead of owning workspace state, so they
can be developed and tested independently. The app owns the controller lifetime.

Icons are bundled SVG assets in `assets/icons/`, rendered directly with
`flutter_svg` through `widgets/icons/asset_icon.dart`. Icon buttons live directly
in `widgets/` because they are interactive controls, not icon artwork. The sidebar
icon uses the exact paths from the
HTML mockup. No custom generator or generated Dart vector files are needed.

Flutter's canvas renderer does not inherit browser/system CSS fonts. The reading
face is bundled **Gelasio**, a Georgia-compatible open font, so the literary
typography works consistently without a font CDN. Its SIL Open Font License is
included in `assets/fonts/OFL.txt`. Interface text uses bundled Inter rather than
Flutter's default sans-serif fallback; its license is `assets/fonts/Inter-OFL.txt`.

## Checks

```sh
flutter analyze
flutter test
flutter build web
```

Scripture fixtures are KJV excerpts (public domain in the United States), not
complete chapters. Commentary is illustrative, not quoted Matthew Henry content.
