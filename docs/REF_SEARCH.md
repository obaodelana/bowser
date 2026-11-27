# Passage search

How typing `gen 2:7` in the search field becomes a reading page. Passage search is reference lookup (books, chapters, verses), not full-text search (`docs/design/` promises the latter someday; it is explicitly not connected). This document follows a query end to end, then covers the history model, the provider wiring, and the UI contract. The trie that completes book names has its own document: `docs/TRIE.md`.

## The pipeline at a glance

```
raw text
  → PassageQuery.parse                 lib/models/passage_query.dart
  → BookIndex.matching(bookText)       lib/data/book_trie.dart
  → PassageSuggester.suggest           lib/data/passage_suggester.dart
  → searchSuggestionsProvider          lib/state/shell_state.dart
  → PassageSearch (inline rows)        lib/ui/widgets/passage_search.dart
```

Every step is asynchronous: the `BibleDB` seam is `Future`-based because the real implementations answer from a database, so the suggester and its provider chain await. Native builds answer through `DriftBibleDB` (sqlite in a background isolate); widget tests and the web get the in-memory `FakeBibleDB`.

## Parsing: `PassageQuery.parse`

Pure tokenization, no catalog knowledge. Rules, in the order they apply:

1. Trim, lowercase.
2. A roman-numeral prefix (`i`, `ii`, `iii` followed by a word boundary) becomes its digit count: `'ii sam 3'` parses as `'2 sam 3'`.
3. The separators `: . , ; ·` become spaces, so `'gen 2:7'`, `'gen 2.7'`, and `'gen 2 7'` are the same query.
4. Tokens are split on whitespace. A token is a number if it is all digits and shorter than five characters.
5. Numbers only (`'1'`, `'2 2'`): everything stays book text, because the leading number may still grow into `'1 samuel'`; it must complete against the catalog, not resolve as a chapter.
6. Digits before letters name the book: `'1 sam 3'` is book text `'1 sam'` at chapter 3, while `'2 the'` is still all book text (no chapter yet).
7. Otherwise letters first, then chapter, then optional verse: `'gen 2:7'` is book `'gen'`, chapter 2, verse 7. A longer typed name works too: `'genesis 2:7'` parses to book text `'genesis'`, which the index resolves to the book with id `'gen'`.
8. Non-numeric tails are dropped: a range query like `'genesis 23:1-6'` loses its verse (`int.tryParse` fails on `'1-6'`) and degrades to the chapter query `'genesis 23'`. Ranges do not parse yet.

`query.isEmpty` (empty book text and no chapter) marks the "show recents" case; `bookText` stays human-readable and is normalized further only by the trie.

## Suggesting: `PassageSuggester`

One suggester per translation (`resourceId`), built over the active translation's `BibleDB` and `BookIndex` by `suggesterProvider`. It returns rows of `SearchSuggestion`: either an anchor (a `StudyTab`, opens into a tab) or a hint line (`anchor == null`, never selectable).

Caps, all `static const` on the class: `_maxRows = 12` (global), `_maxBooks = 8` (matched books considered), `_maxPrefix = 10` (per-stage prefix rows), `_bookStageLevels = 5` (how many chapters a bare book query surfaces).

### Stage: empty query → recents

The five most recent `SearchHistory` entries, most recent first, each showing its hit count (`'1 search'` / `'N searches'`). With no history this is empty, and the UI shows its own fallback copy instead.

### Stage: book only (`'gen'`, `'jo'`), no bare book rows

A book query never shows a row for the book itself. Every matched book (at most 8) surfaces through chapter rows, level by level: chapter 1 of every book, then chapter 2 of every book, and so on up to `_bookStageLevels`. A short prefix like `'jo'` therefore shows all eight matches (John, Job, Joel, Jonah, 1–3 John, Joshua) with at least their first chapter before any book reaches a second.

- History chapters of the matched books come first, with their hit counts, and generated levels skip chapters the history already shows, so a searched `'Genesis 2'` is never listed twice.
- Chapter-row details come from the database: `'N verses'` for generated rows, the hit count for history rows.

### Stage: chapter (`'genesis 2'`)

Chapters of each matched book whose decimal form starts with the typed digits, ascending: `'2'` completes to 2, 20–29. For example `'psalms 2'` prefix-matches 62 chapters (2, 20–29, 200–250) and still yields ten rows. A single matched book whose chapter number exceeds its bound answers with a hint line (`'Genesis has 50 chapters'`); with multiple matches, the book is silently skipped.

### Stage: verse (`'genesis 2:1'`)

Same number-prefix completion within the chapter's verse bound, capped at ten rows. Every verse row anchors at the chapter on the tab chrome: the row label names the verse (`'Genesis 2:3'`), but the anchor's title is `'Genesis 2'` while its `Location` keeps the verse — so the tab menu and page header show the chapter, and the reading view scrolls to the verse (`_rowKeys` + `Scrollable.ensureVisible` in `reading_view.dart`). Out-of-range verses answer `'Genesis 2 has N verses'` when the book was unambiguous. Pages always render the whole chapter regardless of the anchor's verse.

Because anchors are chapter-titled, `StudySession.openTab` treats an anchor with the same resource, book and chapter as an open tab as *navigation*: the verse lands on that tab's back/forward history instead of opening a twin tab.

Note one known simplification: verse rows carry the translation's own `meta().title` (cached per suggester), so the detail line is per-translation without hardcoding.

### Ranking and capping

`_ranked` puts rows the history knows first by hit count, then everything else in generated order. The sort is decorated with the row's generation index as a tiebreak, because Dart's `List.sort` is not stable and equal-hit rows must keep history recency. The global cap of 12 rows applies last.

## History: `SearchHistory` / `SearchHistoryState`

`SearchHistory` (`lib/models/search_history.dart`) is an immutable value object: `record(anchor, time)` returns a copy with the anchor bumped to the front, and new anchors start at one hit. Duplicate anchors are rejected at construction. It is in-memory preview state; reload resets it.

`SearchHistoryState.record` (`lib/state/shell_state.dart`) is the only writer and normalizes on the way in:

- Only bible anchors with a location are recorded; commentary and notes never are.
- Verse-level searches are folded to their chapter twin: `'Genesis 2:3'` records `'Genesis 2'`, so a later `'Genesis 2'` search merges into the same entry. The book's display name comes from the index (`byId`).

## Provider wiring

`lib/state/shell_state.dart`, in dependency order:

- `activeTranslationIdProvider`: the one translation search targets today (a static `'kjv'`; the toolbar selector will write here).
- `translationStoreProvider`: installs the bundled canonical files (`assets/translations/kjv.sqlite`, `asv.sqlite`) into the app support directory, hash-stamped so a republished asset re-installs. `translations.dart` is a platform gateway like the drift one: the io arm does the file work, and the web arm is a stub that never runs.
- `bibleDbForProvider`: a `FutureProvider.family<BibleDB, String>` keyed by `resourceId`. Keep-alive by default in Riverpod 3, so a database opens once per translation and stays open (`ref.onDispose(db.close)`). Native builds call `DriftBibleDB.open(store.pathFor(resourceId))` through the platform gateway `drift_bible_db.dart`; on the web the provider answers `FakeBibleDB` first, so `flutter run -d chrome` stays a working preview.
- `activeBibleDbProvider` → `bookIndexProvider` → `suggesterProvider`: the trie and suggester for the active translation.
- `searchSuggestionsProvider`: a `FutureProvider.autoDispose.family` keyed by the raw query text. Auto-dispose is deliberate, so stale keystrokes drop their in-flight rows instead of landing late.

## UI: `PassageSearch` and where it lives

`lib/ui/widgets/passage_search.dart` renders the field with its results inline below it; there is no overlay menu. The rows are plain children of the page, which has two consequences the code depends on:

- A row's pointer-down can never unmount it. That was a real bug in the overlay era: `onTapOutside` unfocused the field, which hid the menu between pointer-down and pointer-up and cancelled the click. Rows always being mounted makes clicks land.
- Keyboard navigation (`ArrowUp`/`ArrowDown`, hint lines skipped) keeps working while the page scrolls, and a newly highlighted row calls `Scrollable.ensureVisible` post-frame so the selection stays in view.

Behavior contract:

- Enter opens the highlighted selectable row, and click opens the clicked row. Both call `studySessionProvider.notifier.openTab(anchor)`; the session records the recents itself (fire-and-forget), so opening a tab and recording where it came from cannot drift apart. The recents belong to the study space the search happened in.
- A no-match Enter is a no-op: bad spellings never become tabs.
- Escape just unfocuses; the rows stay, because the page owns them.
- While rows are loading, nothing flashes: the widget watches the suggestion future with `.unwrapPrevious()` and only shows the page's `emptyHint` fallback once the query has resolved with nothing selectable.

Hosts:

- New-tab page (`lib/ui/new_tab_view.dart`): the search field with `emptyHint: 'Try John 1:1 …'`; an empty query renders the recents inline, which is why the page has no separate recents list. The page is top-anchored so the field holds its place while results appear.
- Reading view: the bottom search field is an inert trigger (`_SearchTrigger` in `reading_view.dart`). Tapping it raises `_newTabRequested` in `_ReadingArea` (`reading_shell.dart`), which swaps to the new-tab page. Do not wire a live field or an overlay menu back into the reading view; the trigger is intentional.

## Where the text comes from

Suggestion anchors are references only; the page they open resolves through `BiblePageStore` (`lib/data/bible_page_store.dart`), which reads the tab's own translation (`tab.resourceId`) from the registered `BibleDB`:

- A chapter the translation carries becomes a `TabPage`: one `Passage` per verse, no headings.
- A known book whose chapter is missing (a partial file) becomes the honest placeholder page, never a throw.
- Unknown books or resources yield `null`, which means the new-tab state.

The real layer is drift (`lib/data/drift/`): published canonical sqlite files, one per translation. `drift_bible_db.dart` is the platform gateway, so import it and never the arms. The native arm (`drift_bible_db_io.dart`) opens files by path read-only (`PRAGMA query_only`) in a background isolate with migrations disabled: a schema change is a republish, never an on-device migration. The web arm (`drift_bible_db_stub.dart`) exists only so web builds type-check; it throws if ever called, and the provider layer answers the fake before that. `tool/publish_translation.dart` is the only component that knows source schemas; translations are added by publishing, not by teaching the app a format. The Matthew Henry commentary is still a fixture page, not a translation.

## What is not implemented

- Split view, reading preferences, and tab editing. Study-space creation, renaming and deletion are implemented; the per-space **history page** is not — the visit log behind it is recorded and persisted, the page is not built.

## What the tests pin

- `test/passage_query_test.dart`: the parsing rules above.
- `test/fts_query_test.dart`: token extraction, plain-mode prefix query compilation, and naive snippet formatting.
- `test/verse_normalizer_test.dart`: the archaic-English normalizer's golden behavior (the irregular dictionary, the `-eth`/`-est` strip guards, the documented residue); the cross-form unification itself runs end-to-end against real Porter in `search_index_test.dart`.
- `test/search_index_test.dart`: on-device SQLite FTS5 index lifecycle (reconciliation, stamp deltas, contentless deletes, tokenizer and normalizer identity switching, legacy-schema recreation), archaic unification (`'believe'` finds `believeth`), and the canonical ranking (`bm25`, then book order, chapter, verse).
- `test/hive_persistence_test.dart`: Hive-backed storage for tabs, study spaces, the per-space recents and visit logs, and favourites with custom compaction.
- `test/search_suggestions_test.dart`: every stage, meaning recents, level-based book rows (`'gen'`, `'jo'` with the John-epistles reality), prefix caps (`hasLength(10)` on `'genesis 2'`, `'psalms 2'`, `'psalms 119:1'`), bound hints, misspellings, and history ranking with dedupe.
- `test/widget_test.dart`: the UI contract, meaning Enter and click both open, short prefixes render every book, bad spellings open nothing, recents show with counts, live translation switching, and keyword verse searches.
- `test/book_trie_test.dart`: the catalog completion rules (see `docs/TRIE.md`).
