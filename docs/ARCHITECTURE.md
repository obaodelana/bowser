# Architecture

### Models

1. A `StudyLibrary` comprises of
    1. spaces: A list of `StudySpace`s
    2. activeSpaceId: Last selected space
2. A `StudySpace` comprises of
    1. uuid
    2. name
    3. tabs: A list of `Tab`s.
    4. activeTabId
3. A `Tab` contains
    1. uuid
    2. pinned: Whether the tab is pinned or not.
    3. history: A stack of `StudyTab`s (it can hold only a maximum of 25 objects at a time). These are populated when we go from one Scripture to another.
    4. historyIndex: Pointer to `history` stack that holds where the user currently is in history
4. Each `StudyTab` captures the
    1. title
    2. resourceId (which might just be its path)
    3. kind: bible, commentary, note
    4. location:
        1. For Bibles, its book id, chapter and verse
        2. For commentaries, its the same
        3. For notes, its null
5. A `SearchHistory` also keeps track of `StudyTab`s added by searching, but with `hits` and `lastAccessed` for recency.
6. To resolve a `StudyTab`, we use `PageStore` . A `PageStore` interface takes a `StudyTab` and produces a `TabPage`. The internals are handled by the implementor.
7. A `TabPage` is made up of a
    1. title
    2. subtitle
    3. passages: A list of `Passage`s.
8. A `Passage` has
    1. A verse range (start, end)
    2. heading: An optional heading 
    3. text

### Data

1. Scripture lives in *translation files*: one sqlite file per translation (KJV, ASV, ...), shipped as assets and copied onto the device on first use. Nothing is fetched at runtime yet — downloads will join the same seam later.
2. Every translation file follows the same canonical schema:
    1. books: book_id, name, book_order and usfm (the code the source uses, like 'Gen' and '1Sam')
    2. verses: book_id, chapter, verse and body (the text itself)
    3. meta: id, title, language, versification, license, build_date and a content hash
3. A book id is the source's own code lowercased ('gen', '1sam', 'tob'). It is the same string in `Location.bookId`, tab anchors and the databases, so there is no mapping table and no hardcoded canon. Any book a translation carries — apocrypha included — simply works.
4. `BibleDB` is the seam everything reads scripture through. It is asynchronous, and answers:
    1. books: All books the translation carries, in the file's own order
    2. chapters: Chapter numbers available in a book
    3. verses: Verse numbers available in a chapter
    4. verseText: The chapter's text, keyed by verse number
5. Missing content is not an error: unknown books and chapters answer honestly empty, and the UI shows a placeholder page.
6. `DriftBibleDB` is the real implementation. It opens a translation file read-only in a background isolate, with migrations disabled — a schema change is a republish, never an on-device migration.
7. Display names and search abbreviations come from *language packs*: `assets/book-names/<language>.json`, keyed by book id. A book the pack does not know falls back to its code, never a throw. Adding a language means adding a json file, never a Dart change.
8. `TranslationStore` copies the bundled files into the app's support directory, hash-stamped so a republished file re-installs.
9. `tool/publish_translation.dart` is the offline publisher: it reads a source translation database and writes the canonical file. Book codes pass through lowercased, range rows expand to one row per verse, and the output is byte-deterministic.
10. `BiblePageStore` implements the `PageStore`. A bible tab reads its chapter from its own translation (its `resourceId`); the commentary sample still ships as a fixture page; an unknown book or resource yields null (the new-tab state).
11. On the web, sqlite is not available. Platform gateways (`drift_bible_db.dart`, `translations.dart`) compile to stubs, and the providers answer the `FakeBibleDB` — the in-memory mock the widget tests also use.

### Search

1. Passage search is reference lookup — books, chapters, verses — not full-text search.
2. `PassageQuery.parse` turns raw text ('1 sam 3', 'genesis 2:7') into a book text, a chapter and a verse.
3. `BookIndex` indexes every book name and abbreviation (from the language pack) in a prefix trie, and ranks matches: exact match first, then shorter names, then file order.
4. `PassageSuggester` completes the query in stages:
    1. An empty query shows the recent searches.
    2. Book queries surface chapters level by level — chapter 1 of every matched book appears before chapter 2 of any book.
    3. Chapter and verse queries complete by number prefix ('2' completes to 2, 20, 21, ...), capped at 10 rows per stage.
    4. History hits rank their rows first, and generated rows never repeat a chapter the history already covers.
    5. Out-of-range and no-match queries answer with hint lines — never selectable, never a tab.
5. Every accepted search is recorded in the `SearchHistory` at chapter granularity: a verse query opens its verse, but the history keeps the chapter.

### State

1. `shell_state.dart` holds all the providers. Manual Riverpod 3 — no codegen.
2. `studySessionProvider` owns the `StudyLibrary` and mutates it in place. Every mutation ends with `ref.notifyListeners()`.
3. `bibleDbForProvider` maps a `resourceId` to its `BibleDB`, opened once and kept alive for the session. On the web it answers the `FakeBibleDB`.
4. The search chain flows `bookIndexProvider` → `suggesterProvider` → `searchSuggestionsProvider`. The last one is keyed by query text, so stale keystrokes drop.
5. `pageProvider` resolves the active tab's page:
    1. null: The tab references nothing — the new-tab page shows
    2. loading: A quiet 'Loading…' (a recompute of the same tab keeps the old page on screen instead of flashing)
    3. error: A quiet failure line
6. `darkModeProvider` toggles the theme.

### UI

1. `ReadingShell` owns the responsive layout: above 700px a collapsible sidebar, at or below it a full-screen drawer.
2. `_ReadingArea` swaps between the reading view and the new-tab view, and owns the async page lifecycle from `pageProvider`.
3. `ReadingView` renders a chapter: header, passages, and an inert search field that only opens the new-tab page.
4. `NewTabView` holds the live search with its results rendered inline in the page — an empty query shows the recents there.
5. The toolbar carries the sidebar toggle, back/forward (disabled placeholders for now), the reference address, the translation selector and the settings menu.
