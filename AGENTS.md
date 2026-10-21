# AGENTS.md

Flutter web shell preview of the "Quiet reading" design direction (`DESIGN.md`, `docs/design/`). Deliberately small — keep additions lean.

## Commands

- `flutter pub get` then `flutter run -d chrome` (Chrome is the only dev target used so far).
- Verification: `flutter analyze && flutter test` — both must pass before a change is done.
- Single test: `flutter test test/<file>_test.dart`, or append `--plain-name "<test name>"`.
- Run `dart format lib test` before committing; the repo is already fully formatted.

## Architecture (imports point downward in this order)

1. `lib/domain/models/` — `StudySpace`, sealed `StudyTab` (`BibleTab`/`CommentaryTab`) with sealed `Location` anchors, the content primitives `Passage`/`TabPage`, and the `PageStore` (content) / `StudyLibrary` (spaces) seams. Constructors *enforce invariants with `ArgumentError`* (unique tab ids, active ids must belong, non-negative offsets) — tests depend on that. All classes are immutable; mutation goes through out-of-place copies (`StudySpace.addTab`/`removeTab`/`selectTab`).
2. `lib/data/fixtures.dart` — preview pages (`pages`), link tabs (`fixtureLinkTabs`), spaces, and the `FixturePageStore`/`FixtureLibrary` implementations — the only place that resolves a tab to content. Tabs carry references (`resourceId` + a `Location` anchor), never scripture text or retrieval logic.
3. `lib/state/shell_state.dart` — Riverpod 3 **manual providers** (no codegen, no riverpod_lint): `studySessionProvider`, `darkModeProvider`, the seams `studyLibraryProvider` / `pageStoreProvider` (separate: sessions vs content), derived `activeSpaceProvider` → `activeTabProvider` → `pageProvider`, plus presentation providers `linkTabsProvider` → `tabDestinationsProvider` and `tabSummariesProvider`. Notifiers are keep-alive and state is intentionally in memory only (reload resets; persistence is out of preview scope).
4. `lib/ui/` — widgets only. Dumb widgets take data + callbacks; `ConsumerWidget`s watch narrow slices (`ref.watch(provider.select(...))`) so restarts and rebuilds stay local. Shared config (`ReadingPalette`, `ReadingLayout`) is in `lib/ui/config/`.

## Things not to "fix"

- The toolbar **Back/Forward buttons are intentionally disabled placeholders**. History will be per-tab, built from stacks of the immutable `Location` anchors inside tabs — never a session-wide browser-style history list.
- Preview scope rules (`README.md`): search, chapter navigation, tab editing, study-space creation, persistence are not implemented; unavailable controls look disabled or say "preview". Don't invent them silently.
- Icons are bundled SVGs in `assets/icons/` rendered via `AssetIcon`/`flutter_svg` — no icon codegen, no generated Dart vector files.
- Reading text is bundled fonts (`Gelasio` for scripture, `Inter` for chrome); the Flutter canvas renderer does not inherit browser fonts, so use the theme, not arbitrary font stacks.

## Gotchas

- `README.md`'s Structure section predates the `lib/state/` and `lib/ui/config/` folders — trust the tree and this file over it.
- Widget tests pump `ProviderScope(child: BowserApp())` at several viewport sizes, including a ≤700px compact state where the sidebar becomes a full-screen drawer; changes to layout/toolbar/panel must keep both breakpoint states passing.
- State classes (`StudySessionState` and friends) validate at construction and may throw; a mid-rebuild throw surfaces as a widget-test failure, so prefer returning early in notifiers (e.g. unknown ids) instead of constructing invalid states.
