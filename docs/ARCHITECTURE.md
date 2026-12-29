# Architecture

### Models

1. A `StudyLibrary` comprises of
    1. spaces: A list of `StudySpace`s
    2. activeSpaceId: Last selected space
2. A `StudySpace` comprises of
    1. uuid
    2. name — mutable; `rename()` trims it and refuses a blank one (and one longer than 48 characters). The constructor stays permissive, so a damaged file cannot take the library down with it.
    3. tabs: A list of `Tab`s.
    4. activeTabId

    Removing the active tab focuses the tab to its left — or, when it was the leftmost, the one taking its place; with no tabs left, none is active.

    A space is a world of its own: it owns its tabs, its recents and its visit log. `StudyLibrary.addSpace` / `removeSpace` keep the list honest — a space id is unique, and the library always keeps a space, so removing the last one is refused and removing the active one hands the view to a neighbor.
3. A `Tab` contains
    1. uuid
    2. history: A stack of `StudyTab`s (it can hold only a maximum of 25 objects at a time). These are populated when we go from one Scripture to another.
    3. historyIndex: Pointer to `history` stack that holds where the user currently is in history
4. Each `StudyTab` captures the
    1. title
    2. resourceId (which might just be its path)
    3. kind: bible, commentary, note
    4. location:
        1. For Bibles, its book id, chapter and verse
        2. For commentaries, its the same
        3. For notes, its null
5. A `SearchHistory` keeps track of `StudyTab`s added by searching, but with `hits` and `lastAccessed` for recency. It is a **study space's recents**: each space keeps its own.
6. A `SpaceHistory` is a space's **visit log**: every place the reader has been inside it, most recent first, with the time of each visit and a count of repeats. The repeat count is unbounded; the log keeps the 200 most recent distinct places. It is a rolling window because a row is added for chapter-level navigations — search, reference selector, and chapter steps included (while `stepVerse` does not record a new visit) — unlike the recents, whose rows only accrue from searches. It is deliberately separate from a tab's own history, the way a browser keeps its global history apart from a tab's back/forward stack: the tab's stack is per tab and dies with the tab; this is the space-wide record, and it survives the tab being closed.
7. `SpaceRecords` is what one space remembers between sessions — its visit log and its recents — and `SpaceRecordsStore` is the seam that persists it: one key per space id, so a space's memory is written, read and dropped as a whole.
8. To resolve a `StudyTab`, we use `PageStore` . A `PageStore` interface takes a `StudyTab` and produces a `TabPage`. The internals are handled by the implementor.
9. A `TabPage` is made up of a
    1. title
    2. subtitle
    3. passages: A list of `Passage`s.
10. A `Passage` has
    1. A verse range (start, end)
    2. heading: An optional heading 
    3. text

### Data

1. Scripture lives in *translation files*: one sqlite file per translation (KJV, ASV, ...), shipped as assets and copied onto the device on first use. Nothing is fetched at runtime yet. Downloads will join the same seam later.
2. Every translation file follows the same canonical schema:
    1. books: book_id, name, book_order and usfm (the code the source uses, like 'Gen' and '1Sam')
    2. verses: book_id, chapter, verse_start, verse_end and body — one row per passage of text. A row usually spans a single verse, but a span like 1–2 carries its text once and the UI labels it '1–2'.
    3. meta: id, title, language, versification, license, build_date and a content hash
3. A book id is the source's own code lowercased ('gen', '1sam', 'tob'). It is the same string in `Location.bookId`, tab anchors and the databases, so there is no mapping table and no hardcoded canon. Any book a translation carries simply works.
4. `BibleDB` is the interface everything reads scripture through. It is asynchronous, and answers:
    1. books: All books the translation carries, in the file's own order
    2. chapters: Chapter numbers available in a book
    3. verses: Verse numbers available in a chapter
    4. verseRows: The chapter's verse rows in order — one text per verse range, spans included
5. Missing content is not an error: unknown books and chapters answer honestly empty, and the UI shows a placeholder page.
6. The library is the real implementation. It holds every installed translation in one file, read through `LibraryBibleDB` views on a single connection.
7. Display names and search abbreviations come from *language packs*: `assets/book-names/<language>.json`, keyed by book id. A book the pack does not know falls back to its code. Adding a language means adding a json file.
8. `TranslationStore` copies the bundled files into the app's support directory, hash-stamped so a republished file re-installs.
9. `tool/publish_translation.dart` is the offline publisher: it reads a source translation database and writes the canonical file. Book codes pass through lowercased, range rows pass through as spans (one text, labeled '1–2' in the UI), and the output is byte-deterministic.
10. `BiblePageStore` implements the `PageStore`. A bible tab reads its chapter from its own translation (its `resourceId`). An unknown book or resource yields null (the new-tab state).
11. `CachedBibleDB` decorates a `BibleDB` and keeps its answers in memory. There is **one per translation, shared by every study space** — the text belongs to the translation file, not to the workspace, so a new space is served from memory like any other. The small answers (a book's chapters, a chapter's verse numbers) are memoized without bound; the heavy one (the chapter's text) is bounded by a byte budget of about the whole KJV, with an entry ceiling behind it.
12. On the web, sqlite is not available. `FakeBibleDB` is used (for now).
13. `SpaceRecordsStore` persists what a study space remembers: one key per space id in `bowser_space_records_v1`, holding that space's visit log and its recents together.

### Search

1. Passage search is reference lookup, not full-text search (for now).
2. `PassageQuery.parse` turns raw text ('1 sam 3', 'genesis 2:7') into a book text, a chapter and a verse.
3. `BookIndex` indexes every book name and abbreviation (from the language pack) in a prefix trie, and ranks matches: exact match first, then shorter names, then file order.
4. `PassageSuggester` completes the query in stages:
    1. An empty query shows the recent searches.
    2. Book queries surface chapters level by level, i.e., chapter 1 of every matched book appears before chapter 2 of any book.
    3. Chapter and verse queries complete by number prefix ('2' completes to 2, 20, 21, ...), capped at 10 rows per stage.
    4. History hits rank their rows first, and generated rows never repeat a chapter the history already covers.
    5. Out-of-range and no-match queries answer with hint lines.
5. Every accepted search is recorded in the **active space's** recents at chapter granularity: a verse query opens its verse, but the recents keep the chapter. Another space's recents never surface here.

### State

1. `shell_state.dart` holds all the providers.
2. `studySessionProvider` owns the `StudyLibrary` and mutates it in place. Sessions start from one empty space named 'Default' — tabs appear only as the user searches. Every mutation (`openTab`, `selectTab`, `selectSpace`, `closeTab`, `createSpace`, `renameSpace`, `deleteSpace`) ends with `ref.notifyListeners()`.
3. `bibleDbForProvider` maps a `resourceId` to its `BibleDB`, opened once and kept alive for the session.
4. The search chain flows `bookIndexProvider` → `suggesterProvider` → `searchSuggestionsProvider`. The last one is keyed by what is currently in the search box.
5. `spaceRecordsProvider` holds what every study space remembers, keyed by space id: its visit log and its recents. The recents feed the suggester; the visit log powers `"Continue reading"` (`continueReadingProvider`), `"Top in <space>"` (`topPassagesInActiveSpaceProvider`), and the future history page.
6. `pageProvider` resolves the active tab's page:
    1. null: The new-tab page shows
    2. loading: A quiet 'Loading…' (a recompute of the same tab keeps the old page on screen instead of flashing)
    3. error: A quiet failure line
7. `darkModeProvider` toggles the theme.

### UI

1. `ReadingShell` owns the responsive layout: above 700px a collapsible sidebar, at or below it a full-screen drawer.
2. `_ReadingArea` swaps between the reading view and the new-tab view, and owns the async page lifecycle from `pageProvider`.
3. `ReadingView` renders a chapter: header, passages, and a search row — disabled chapter arrows, a favourite placeholder, and an inert search field that only opens the new-tab page.
4. The sidebar lists the space's tabs as one flat list. The trailing × on a row closes it: the closed tab's left neighbor becomes active, and closing the last tab returns to the new-tab page.
5. `StudySpaceSwitcher` sits at the foot of the sidebar: it lists the spaces, names the one in view, and carries "New study space" plus each space's own menu (rename, or delete with a confirmation). The name prompt is one dialog for both creating and renaming.
6. `NewTabView` holds the live search with its results rendered inline in the page (an empty query shows the recents there). The page carries the study space's id as its key, so each space's page opens with its own draft.
