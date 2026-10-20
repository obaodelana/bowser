# Bowser

A Flutter web visual shell for the **Quiet reading** direction in `docs/design/`
and `DESIGN.md`.

```sh
flutter pub get
flutter run -d chrome
```

## Preview scope

- Warm light/dark reading surfaces, compact vertical tabs, and selectable text.
- KJV excerpts and explicitly illustrative commentary from the HTML mockups.
- Fixture tab navigation, in-app back/forward, study-space switching, new-tab
  sample references, and a settings theme toggle.
- Responsive full-viewport layout; no design-review controls or fake OS chrome.
- At 700px and below, the sidebar is hidden. A toolbar panel button opens it
  full-screen; selecting a tab/space, Close, Escape, or Back dismisses it. Desktop
  keeps the 205px sidebar. Shortcut hints remain desktop-only.

This is not a complete Bible reader. Search, chapter navigation, split view,
reading preferences, tab editing, and study-space creation are not implemented.
Unavailable actions are disabled or explicitly identified as previews. All state
is in memory; reload resets the workspace. No backend or account is required.

## Structure

- `lib/data/fixtures.dart`: immutable preview documents and study spaces.
- `lib/ui/shell_controller.dart`: small observable preview state.
- `lib/ui/theme.dart`: Quiet reading palette and chrome styling.
- `lib/ui/bowser_app.dart`: app lifecycle and theme selection.
- `lib/ui/reading_shell.dart`: workspace composition and controller wiring.
- `lib/ui/sidebar/`: passage tabs, tab groups, and study-space switcher.
- `lib/ui/toolbar/`: toolbar, reference address, translation, and settings menus.
- `lib/ui/reader/`: chapter header, section headings, and scripture paragraphs.
- `lib/ui/widgets/`: reusable search and icon-button controls.
- `lib/ui/reading_view.dart` and `new_tab_view.dart`: page compositions.

Components accept data and callbacks instead of owning workspace state, so they
can be developed and tested independently. The app owns the controller lifetime.

The study-space icon's editable source is `assets/icons/study_space.svg`.
`python3 tool/generate_study_space_icon.py` compiles it into committed Dart drawing
commands. No SVG runtime parser, network request, or asset load is needed. Check
the generated file with `python3 tool/generate_study_space_icon.py --check`.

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
