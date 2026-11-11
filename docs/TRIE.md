# The book index and its prefix trie

[book_trie.dart](../lib/data/book_trie.dart) holds `PrefixTrie`, `normalizeKey`, and `BookIndex`.

## The three pieces

| Piece | Role |
| --- | --- |
| `normalizeKey(String)` | Raw text → trie key: lowercased, everything but `[a-z0-9]` stripped. `'1 Sam.'` and `'1 sam'` collide into `'1sam'`. |
| `PrefixTrie<V>` | A character-node trie mapping normalized keys to values. |
| `BookIndex` | The searchable book catalog: one trie over every book name and abbreviation, plus the ranking the search results need. |

## `PrefixTrie<V>`

Deliberately minimal:

- **Nodes** hold a `Map<String, _TrieNode>` keyed by single characters and a `List<V> values`. A value lives on the node where its key *ends*, so keys that are prefixes of each other ('jo' is an abbreviation of 'john') each keep their own entry.
- **`add(key, value)`** walks/creates the node chain and appends the value unless the node already holds it. Values per node are deduplicated and kept in **insertion order**.
- **`valuesFor(prefix)`** walks the prefix; a missing child returns an empty const set (a miss, not an error). Otherwise it collects the node's values plus every descendant's, depth-first, so results come back in insertion order, deduplicated into a `Set<V>`.

Callers must pass keys through `normalizeKey` themselves; `add` and `valuesFor` never normalize. `BookIndex` is the only in-repo caller and does so consistently.

At book-catalog scale (a few hundred books and aliases at most) none of this is performance-sensitive: a lookup is one O(len) walk plus one small subtree walk. The trie exists for correctness of prefix semantics, not speed.

## `BookIndex`

Built from whatever list of `Book` values a `BibleDB.books()` returns; there is no book table in Dart. Every book id is the source translation file's own code, lowercased ('gen', '1sam', 'tob'), and the same string shows up in `Location.bookId`, tab anchors, and the databases, so books the app has never heard of (apocrypha included) work with no code changes. Each book contributes:

- its **normalized name** (`'Genesis'` becomes `'genesis'`), and
- every **normalized abbreviation** (`'gen'`, `'ge'`, `'gn'`, …).

Names and abbreviations are data too: they come from the language pack in `assets/book-names/eng.json`, parsed by `book_names.dart` and loaded by `loadBookPack` in `book_pack.dart` (the publisher tool shares the same class). A book the pack does not know falls back to the translation file's stored name, then to its raw code, so the index never throws on an unknown book.

### Ranking (`matching(bookText)`)

`matching` normalizes the query, collects the matching book ids, and sorts:

1. **Exact match first**: the key equals the book's normalized name *or* one of its normalized abbreviations. This is why `'jo'` (a literal abbreviation of John) ranks John ahead of Job and Joel, and `'gen'` ranks Genesis alone.
2. **Shorter name first**: `'samuel'` surfaces '1 Samuel' before '2 Samuel' is even distinguishable, so among partials the likeliest completions come first.
3. **File order**: remaining ties break by the book's position in the list `books()` returned (the translation file's `book_order` column for real databases, the fake's canonical order for tests and the web).

An empty key after normalization returns an empty list; a misspelling that prefix-matches nothing also returns nothing. Callers turn that into a "no matching book" hint row, never an error.

### Aliases are shared on purpose

Several books deliberately share an abbreviation key, which is what makes bare names complete to both volumes: `'samuel'` covers 1 & 2 Samuel, `'kings'` covers 1 & 2 Kings, `'corinthians'` covers both Corinthians, and `'john'` covers the gospel **and** the three epistles (each epistle lists `'john'` among its abbreviations). Consequences worth knowing:

- `'john'` completes to four books, gospel first.
- `'jo'` matches eight books (the five you'd expect **plus** 1–3 John via the shared `'john'` key), which is why the suggester caps matched books rather than assuming a handful.
- Removing a shared alias is an edit to the pack JSON (`assets/book-names/eng.json`), not a code change; it reshapes what short prefixes offer.

## Where the index lives at runtime

`bookIndexProvider` (`lib/state/shell_state.dart`) builds one `BookIndex` from the **active translation's** `BibleDB.books()`, so the catalog reflects exactly the books a translation file carries (partial files contribute fewer books). It is a keep-alive `FutureProvider`: the trie is built once per translation and reused for every keystroke.

Two consumers:

- `PassageSuggester`: `matching()` drives the book stage of suggestions.
- `SearchHistoryState.record`: `byId()` resolves a searched location's book back to its display name when folding a verse search into its chapter-twin history entry.

## What the tests pin

`test/book_trie_test.dart` locks in the observable contract: name and abbreviation completion ('gen', 'gn', 'ps', 'jn'), split books surfacing together ('samuel' → '1sam' and '2sam', 'kings' → '1kgs' and '2kgs'), the gospel-plus-epistles behavior of 'john', exact-match precedence over longer partials ('jo'), and misspellings or empty queries completing to nothing.

## Changing things safely

- Adding a language: drop `assets/book-names/<language>.json` and have the translation file declare it in its metadata. No Dart changes.
- Adding books (apocrypha, new editions): publish a translation file that carries them; identity flows through automatically. Optionally add pack entries for display names; without one, the book shows and searches by its raw code.
- Editing aliases: edit the pack JSON. Keep abbreviations lowercase alphanumeric, because `normalizeKey` will not rescue mixed-case aliases with punctuation.
- Adding a second value type to the trie: `PrefixTrie` is generic and insertion-ordered, but values per node are deduplicated by equality, so equal values at one key collapse.
- Do not add normalization inside the trie; the normalize step is a separate, tested function precisely so query parsing and indexing normalize identically.
