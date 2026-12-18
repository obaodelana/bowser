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
  below the recent searches, and 'View all' opens the right panel bar
  (the new-tab view's own panel). The right panel belongs to a tab —
  each tab carries its own, toggled with the toolbar's panel button;
  closing keeps what it showed, reopening restores it. On a Bible tab
  the panel reads the tab's current verse across every installed
  translation (verse 1 when nothing is selected), with '<'/'>' arrows at
  the panel's bottom stepping through the chapter — each step lands on
  the tab's own back/forward history. Double-tap verse tools are still
  deferred.
- Real **BAB (Berean Annotated Bible)** and **KJV (King James Version)**
  text from their published canonical rich-format sqlite files, and explicitly
  illustrative commentary from the HTML mockups. They are the two bundled
  translations; the other prepared public-domain editions live in the
  [rich-bibles-sqlite](https://github.com/kingo-coder/rich-bibles-sqlite)
  repository. Both carry section headings, footnotes and the words of Jesus
  in red encoded as inline markup; BAB adds inline annotations and Hebrew/Greek
  glosses, and KJV adds divine-name markup, poetry lines and Strong's-numbered
  words (Strong's numbers are preserved in the file but hidden in the UI for
  now). Verses fold into continuous paragraphs and break only at paragraph and
  poetry-line breaks, with attached footnotes gathered beneath the paragraph;
  cross-reference annotations and footnote links open in a new tab.
- Full-text verse search: queries that do not match a reference complete against
  an on-device FTS5 index (prefix matching, bm25 ranking with a canonical
  book/chapter/verse tiebreak, archaic-English normalization so `believeth`
  answers `believe`, naive snippets), grouped under a 'Verses' heading; opening a hit
  navigates to the chapter seated at the verse. The reading view remembers each
  tab's scroll position, so switching tabs away and back keeps your place.
- Fixture tab navigation, per-tab back/forward history in the toolbar
  (retracing searches, chapter steps and verse steps, greyed at the ends),
  study-space switching, translation switching (the address controls list the
  bundled BAB and KJV translations), and a settings theme toggle.
- Study spaces are yours to make: the switcher at the foot of the sidebar
  lists them, names the one in view, and creates, renames and deletes them.
  A space is a world of its own — its tabs, its recents and its visit log
  stay inside it, and only favourites follow you everywhere.
- Persistence: tabs, study spaces, per-space recents and visit logs,
  favourites and user prefs
  (last chosen translation, theme) are persisted
  via Hive with tailored compaction strategies; reload restores your workspace.
- Responsive full-viewport layout; no design-review controls or fake OS chrome.
- At 700px and below, or on short landscape viewports (under 480px tall), the
  sidebar is hidden. On reading pages a rounded tab-count box before the
  bottom bar's overflow menu (and the new-tab page's Tabs FAB) opens it as a
  drawer-width overlay sheet; selecting a tab/space, Close, Escape, or Back
  dismisses it. Desktop has a collapsible 240px sidebar, toggled with the
  same always-visible toolbar icon. Its collapsed state survives window
  resizing (not reload). Shortcut hints remain desktop-only.

This is not a complete Bible reader. Passage lookup **is** wired: typing a book
name or abbreviation (with optional chapter and verse) in the new-tab search
field completes through a local prefix trie and opens the passage as a study
tab; chapters a translation does not carry open as an honest placeholder page.
A verse reference opens chapter-titled chrome with the view seated at the
verse, and every reference open — fresh rows, recents and history rows alike —
lands in your chosen translation, never the one that first recorded it. The
results render inline in the page — an empty query shows the recent searches
there — and the search field stays pinned while the results scroll. Keyword
(non-reference) searches are the only ones the new-tab page remembers:
returning restores the query and its results until the field is cleared; a
successful reference query clears it instead. Reading pages use the unified
browser bar (top on desktop, bottom on mobile): the address is
translation/book/chapter dropdowns and the search field is the omnibox —
Cmd/Ctrl+L focuses it (blank — the address dropdowns name the current
reference; any existing text is selected for overwrite); results open in an anchored popover and a choice there overrides
the active tab (pushed onto its history) instead of opening a second one.
The new-tab page itself carries no bar (Favourites + Theme top-right, Tabs
FAB bottom-right). Keyboard shortcuts: Cmd/Ctrl+T opens the new-tab
page, Cmd/Ctrl+W closes the active tab, Ctrl+Tab and Ctrl+Shift+Tab cycle the
open tabs, and the arrow keys walk the reading page — left/right step chapters,
up/down step verses within the chapter. Keyword search offers the top 20 verse
hits merged across every installed translation and deduplicated by reference,
so one verse surfaces once — in your chosen translation when it has a hit
there, every row attributing its translation. Searches are recorded in the study space's own
chapter-level recents, which feed the completion list. Reading preferences and
tab editing are not implemented; neither is the per-space history page — the
visit log behind it is recorded and persisted, the page is not built.
Unavailable actions are disabled or
explicitly identified as previews. No backend or account is required.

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
