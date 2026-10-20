# Bowser visual explorations

Open `../index.html` directly in a browser, or serve the project directory with `python3 -m http.server 4173`.

Three visual directions share the same vertical-tab layout:

1. **Familiar** — conventional browser chrome with a softly elevated reading surface.
2. **Soft glass** — a single translucent canvas, with text resting directly on the glass.
3. **Quiet reading** — flatter, warmer neutrals and more editorial typography.

The review controls switch direction, theme, and static example states. Sidebar tabs switch fixture content. Search, pinning, emoji assignment, and browser controls are visual examples only, not product functionality. The tab menu can be displayed with the review control or a right-click on a tab; Escape dismisses it. The bottom-left study-space switcher replaces the profile area. Its example spaces show separate pinned/open tab groups, and new empty spaces can be previewed in memory (not persisted). Notes belong to the study-space concept; a notes editor is not implemented. The top-right gear represents app settings.

The app has no homepage. The minimal centered new-tab search is a new-tab state, not a dashboard. Each reading page retains its bottom search field. Tabs have no default icons. Translation selection lives in the address bar; only KJV fixtures are loaded, so other translations are shown as unavailable rather than relabeling KJV text.

Design contract: familiar Arc/Dia-inspired browser shell; neutral light/dark themes; constrained readable text; subtle material depth; no decorative wallpaper, dashboard, or AI features. Smaller screens retain the vertical rail in a compact layout. System fonts and inline SVG avoid network dependencies. Reference images in `../design-ideas/` are inspiration only and are not embedded.

Bible fixtures use KJV text (public domain in the United States). Commentary is explicitly labeled illustrative text, not attributed source material. This is a visual study, not a production Bible app.
