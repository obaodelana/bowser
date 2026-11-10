# AGENTS.md

Flutter web shell preview of the "Quiet reading" design direction (`DESIGN.md`, `docs/design/`). Deliberately small — keep additions lean.

## Commands

- `flutter pub get` then `flutter run -d chrome`.
- Verification: `flutter analyze && flutter test` — both must pass before a change is done.
- Single test: `flutter test test/<file>_test.dart`, or append `--plain-name "<test name>"`.
- Run `dart format lib test` before committing; the repo is already fully formatted.

## Architecture (imports point downward in this order)

1. `lib/domain/models/` — the ground-truth model. **Immutable value objects**: `StudyTab` (required title, `StudyTabKind` enum, `resourceId`, nullable `Location` — null only for notes; value equality), one unified `Location` (book/chapter/verse) serving Bibles and commentaries, `search_history.dart` (`SearchEntry`/`SearchHistory`, exercised only by `study_models_test.dart`; no app code reads it yet), and the content primitives `Passage` (`start`/`end`)/`TabPage`. **Mutable containers**: `StudyLibrary` (spaces + `activeSpaceId`), `StudySpace` (uuid, `name`, tab list, `activeTabId`; kept by decision — the spec omits it but the UI needs it) with in-place `addTab`/`removeTab`/`selectTab`, and `Tab` (uuid, mutable `pinned`/`historyIndex` over an append-only mutable `history` capped at `studyHistoryLimit` 25, `currentStudyTab`/`firstStudyTab`, in-place `push`/`back`/`forward`/`togglePin`). Constructors *enforce invariants with `ArgumentError` or asserts* (unique tab uuids, active ids must belong, history bounds) and mutators re-check them (unknown ids/duplicates throw) — tests depend on that.
2. `lib/data/fixtures.dart` — preview pages (`pages`), link anchors (`fixtureLinkTabs`), and the `FixturePageStore` implementation — the only place that resolves an anchor to content. Anchors carry references (`resourceId` + a `location`), never scripture text or retrieval logic; `fixtureResourceNames` is preview-only display metadata for the reference menu. `buildFixtureLibrary()` builds a **fresh mutable library per call** — the session owns the one it is handed (a shared global would leak across providers/tests).
3. `lib/state/shell_state.dart` — Riverpod 3 **manual providers** (no codegen, no riverpod_lint): `studySessionProvider` (a `StudySession` Notifier seeding + mutating its `StudyLibrary` in place), `darkModeProvider`, the seams `studyLibraryProvider` (fresh library per container) / `pageStoreProvider` (separate: sessions vs content), derived `activeSpaceProvider` and `activeTabProvider` (both watch `studySessionProvider` directly) → `pageProvider`, plus presentation providers `linkTabsProvider` → `tabDestinationsProvider`. **Rebuild contract**: container state mutates in place, so every mutating session method must end with `ref.notifyListeners()` (see `_notify`); a derived provider watching another derived provider whose exposed object is identity-stable would never see in-place changes — that is why `activeTabProvider` reads the session, not `activeSpaceProvider`. `openTab` dedupes on anchor equality and generates `sample-N` uuids for link-opened tabs. Notifiers are keep-alive and state is intentionally in memory only (reload resets; persistence is out of preview scope).
4. `lib/ui/` — widgets only. Dumb widgets take data + callbacks; `ConsumerWidget`s watch narrow slices (`ref.watch(provider.select(...))`) so restarts and rebuilds stay local. Shared config (`ReadingPalette`, `ReadingLayout`) is in `lib/ui/config/`.

## Things not to "fix"

- The toolbar **Back/Forward buttons are intentionally disabled placeholders**. The per-tab machinery already exists in the model (`Tab.history`/`historyIndex`, `push`/`back`/`forward`) — wiring the buttons is a separate change, and history must stay per-tab, never a session-wide browser-style list.
- The tab row's close/more icon is a decorative hover affordance (`IgnorePointer`, no callback), not a wired action. `StudySession` exposes only `selectTab`/`openTab`/`selectSpace`; the model's `removeTab`/`togglePin` have no session mutation yet — add one (ending in `_notify()`) before wiring UI actions to them.
- Preview scope rules (`README.md`): search, chapter navigation, tab editing, study-space creation, persistence are not implemented; unavailable controls look disabled or say "preview". Don't invent them silently.
- Icons are bundled SVGs in `assets/icons/` rendered via `AssetIcon`/`flutter_svg` — no icon codegen, no generated Dart vector files.
- Reading text is bundled fonts (`Gelasio` for scripture, `Inter` for chrome); the Flutter canvas renderer does not inherit browser fonts, so use the theme, not arbitrary font stacks.

## Gotchas

- `README.md`'s Structure section predates the `lib/state/` and `lib/ui/config/` folders — trust the tree and this file over it.
- Widget tests pump `ProviderScope(child: BowserApp())` at several viewport sizes, including a ≤700px compact state where the sidebar becomes a full-screen drawer; changes to layout/toolbar/panel must keep both breakpoint states passing.
- State classes validate at construction **and their mutators throw** (`StudySpace.addTab`, `StudyLibrary.selectSpace`, `Tab.back`…); a mid-rebuild throw surfaces as a widget-test failure, so prefer returning early in notifiers (e.g. unknown ids) instead of constructing invalid states. In a mutating container, forgetting `ref.notifyListeners()` after a mutation means stale UI with a passing-looking model — every session mutation ends with `_notify()`.
