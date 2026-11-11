# The book index and its prefix trie

How book-name completion works: `lib/data/book_trie.dart` holds `PrefixTrie`,
`normalizeKey`, and `BookIndex` — the catalog every passage search completes
against. This document explains the identity model, the trie's shape, the
ranking rules, and the edges that are easy to get wrong. The consumer side
(query parsing, suggestion stages, providers) is covered in
`docs/passage-search.md`.

## Book identity is data, not code

There is **no book table in Dart and no canon hardcode**. Every book id is
the source translation file's own book code, lowercased — `'gen'`, `'1sam'`,
`'tob'` — and the *same string* appears in `Location.bookId`, tab anchors,
and the translation databases. Consequences worth internalizing:

- Adding a translation that carries books the app has never heard of —
  apocrypha, a new edition — works with **zero code changes**: the file
  proves the books exist, and ids flow through unchanged.
- Nothing validates a book id against a fixed canon; "unknown book" simply
  means "no database knows it".

What *is* data-driven separately is the **display layer**: names and search
abbreviations come from per-language pack files, not from the book identity
itself (below).

## The four pieces

| Piece | File | Role |
| --- | --- | --- |
| `normalizeKey(String)` | `book_trie.dart` | Raw text → trie key: lowercased, everything but `[a-z0-9]` stripped. `'1 Sam.'` and `'1 sam'` collide into `'1sam'`. |
| `PrefixTrie<V>` | `book_trie.dart` | A character-node trie mapping normalized keys to values. |
| `BookNames` / `loadBookPack` | `book_names.dart`, `book_pack.dart` | Per-language display names + search abbreviations, parsed from `assets/book-names/<language>.json`. |
| `BookIndex` | `book_trie.dart` | The searchable catalog: one trie over every book's name and abbreviations, plus the ranking search needs. |

## Language packs — where names and abbreviations live

`assets/book-names/<language>.json` (currently `eng.json`, 81 entries —
the 66-book canon *plus* apocrypha like Tobit) parses into `BookNames`:

```json
{"books": {"gen": {"name": "Genesis", "abbr": ["gen", "ge", "gn"]}}}
```

- **Pure Dart, shared**: the app loads it through `loadBookPack(language)`
  (`book_pack.dart`, via `rootBundle`); the publisher tool
  (`tool/publish_translation.dart`) uses the same class from `dart:io`.
  Adding a language means dropping a JSON file in assets — never touching
  Dart.
- **Graceful by design**: `nameFor`/`abbreviationsFor` take explicit
  fallbacks, and a missing or malformed pack degrades to
  `BookNames.empty` — `loadBookPack` catches `FormatException` and
  `FlutterError` and never throws. A book the pack does not know stays
  openable and searchable **by its code** (the code is both the fallback
  name and the fallback abbreviation).
- **Which pack a translation uses**: `DriftBibleDB` reads the file's own
  `meta.language` (falling back to `'eng'`) and loads that pack once;
  `FakeBibleDB` always loads `'eng'`.
- `loadBookPack` wraps its asset load in a long `timeout` whose
  `onTimeout` re-awaits the same cached future. That wrapper is
  **load-bearing in widget tests**: under the automated binding's
  fake-async zone a bare `await` inside a provider chain can silently
  never resume while `pumpAndSettle` advances fake time. Do not simplify
  it away.

## `PrefixTrie<V>`

Deliberately minimal:

- **Nodes** hold a `Map<String, _TrieNode>` keyed by single characters and
  a `List<V> values`. A value lives on the node where its key *ends*, so
  keys that are prefixes of each other (`'jo'` is an abbreviation of
  `'john'`) each keep their own entry.
- **`add(key, value)`** walks/creates the node chain and appends the value
  unless the node already holds it — values per node are deduplicated and
  kept in **insertion order**.
- **`valuesFor(prefix)`** walks the prefix; a missing child returns an
  empty const set (a miss, not an error). Otherwise it collects the node's
  values plus every descendant's, depth-first — results come back in
  insertion order, deduplicated into a `Set<V>`.

Callers must pass keys through `normalizeKey` themselves; `add` and
`valuesFor` never normalize. `BookIndex` is the only in-repo caller and
does so consistently.

At book-catalog scale (tens to a couple hundred books, a few hundred
aliases) none of this is performance-sensitive: a lookup is one O(len)
walk plus one small subtree walk. The trie exists for correctness of
prefix semantics, not speed.

## `BookIndex`

Built from whatever list of `Book` values a `BibleDB.books()` returns —
`Book` carries `id` (the lowercase source code), `name`, and
`abbreviations`, all already resolved through the language pack. Each book
contributes its **normalized name** and every **normalized abbreviation**
to the trie.

The index mirrors the database exactly:

- **`DriftBibleDB.books()`** passes through **every book the file
  carries** — no canon filter, apocrypha included — ordered by the file's
  `book_order` column, named from the file's language pack with the
  file's stored `name` (then the raw code) as fallback.
- **`FakeBibleDB.books()`** serves the 66-book chapter-bound table in
  canonical order, named from the `'eng'` pack with the code as fallback.

### Ranking (`matching(bookText)`)

`matching` normalizes the query, collects the matching book ids, and sorts:

1. **Exact match first** — the key equals the book's normalized name *or*
   one of its normalized abbreviations. `'jo'` is a literal abbreviation
   of John, so John ranks ahead of Job and Joel; `'gen'` ranks Genesis
   alone.
2. **Shorter name first** — among partials, the likeliest completions are
   the shortest.
3. **File order** — remaining ties break by the book's position in the
   `books()` list the index was built from: the translation file's
   `book_order` (drift) or the fake's canonical order. The code comment on
   `BookIndex` still says "canonical order"; the operative source of order
   is the list it was handed.

An empty key after normalization returns an empty list; a misspelling that
prefix-matches nothing also returns nothing — callers turn that into a
"no matching book" hint row, never an error.

### Shared aliases are pack data

Aliases deliberately overlap across books, which is what makes bare names
complete to both volumes: `'samuel'` → `'1sam'` + `'2sam'`, `'kings'` →
`'1kgs'` + `'2kgs'`, and `'john'` → the gospel **and** the three epistles
(each lists `'john'` among its abbreviations). Consequences:

- `'john'` completes to four books, gospel first.
- `'jo'` matches eight books (Job, Joel, John, Jonah, Joshua **plus**
  1–3 John via the shared `'john'` key) — this is why the suggester caps
  matched books rather than assuming a handful.
- Reshaping what short prefixes offer is an edit to the pack JSON, not to
  code.

## Where the index lives at runtime

`bookIndexProvider` (`lib/state/shell_state.dart`) builds one `BookIndex`
from the **active translation's** `BibleDB.books()`, so the catalog
reflects exactly the books that translation carries. It is a keep-alive
`FutureProvider`: the trie is built once per translation and reused for
every keystroke.

Two consumers:

- `PassageSuggester` — `matching()` drives the book stage of suggestions.
- `SearchHistoryState.record` — `byId()` resolves a searched location's
  book back to its display name when folding a verse search into its
  chapter-twin history entry.

## What the tests pin

`test/book_trie_test.dart` locks in the observable contract against the
fake's `'eng'` pack: name and abbreviation completion with the real ids
(`'gen'`, `'gn'` → `'gen'`; `'ps'`; `'jn'` → `'john'`), split books
surfacing together (`'samuel'` → `['1sam', '2sam']`, `'kings'` →
`['1kgs', '2kgs']`), the gospel-plus-epistles behavior of `'john'`,
exact-match precedence over longer partials (`'jo'`), and
misspellings/empty queries completing to nothing.

## Changing things safely

- **Adding a language**: drop `assets/book-names/<language>.json` and make
  translation files declare that `meta.language`. No Dart changes.
- **Adding books (apocrypha, new editions)**: publish a translation file
  that carries them — identity flows through automatically. Optionally add
  pack entries for display names; without one, the book shows and searches
  by its raw code.
- **Editing aliases**: edit the pack JSON; remember shared aliases (like
  `'john'`) intentionally pull multiple books into short prefixes.
- **Adding a second value type to the trie**: `PrefixTrie` is generic and
  insertion-ordered; but values-per-node are deduplicated by equality, so
  equal values at one key collapse.
- Do not add normalization inside the trie — the normalize step is a
  separate, tested function precisely so query parsing and indexing
  normalize identically.
