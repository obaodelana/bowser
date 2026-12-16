---
name: Bowser
colors:
  background: '#e8e9e8'
  on-background: '#272a2c'
  surface: '#e9ecee'
  surface-container: '#e2e5e7'
  surface-bright: '#ffffffd1'
  on-surface: '#292c2f'
  on-surface-variant: '#71767b'
  outline-variant: '#222b3217'
  primary: '#292c2f'
  primary-container: '#ffffffd9'
  on-primary-container: '#292c2f'
  focus-ring: '#647f99'
  input-surface: '#ffffffe6'
  hover-overlay: '#ffffff66'
  dark-background: '#222527'
  dark-surface: '#2c3034'
  dark-surface-container: '#272b2f'
  dark-surface-bright: '#1d2023eb'
  dark-on-surface: '#e0e2e3'
  dark-on-surface-variant: '#999fa4'
  dark-outline-variant: '#e3ebf117'
  dark-primary-container: '#ffffff17'
  dark-input-surface: '#2d3135f0'
  dark-hover-overlay: '#ffffff0a'
  glass-surface: '#d9dee0'
  glass-page: '#ffffff3d'
  glass-address-surface: '#ffffff78'
  glass-active: '#ffffffab'
  glass-input-surface: '#ffffffc4'
  dark-glass-surface: '#333a3e'
  dark-glass-page: '#ffffff03'
  dark-glass-address-surface: '#1e2327ab'
  dark-glass-active: '#ffffff1a'
  dark-glass-input-surface: '#32393ee6'
  reading-surface: '#efefec'
  reading-sidebar: '#eaeae6'
  reading-page: '#fafaf7'
  reading-active: '#f8f8f4'
  reading-active-edge: '#8a9185'
  dark-reading-surface: '#272925'
  dark-reading-sidebar: '#252723'
  dark-reading-page: '#1e211e'
  dark-reading-active: '#32362f'
typography:
  chapter-title:
    fontFamily: Georgia, 'Times New Roman', serif
    fontSize: 44px
    fontWeight: '400'
    lineHeight: '1.1'
    letterSpacing: -1.5px
  scripture-body:
    fontFamily: Georgia, 'Times New Roman', serif
    fontSize: 18px
    fontWeight: '400'
    lineHeight: '1.95'
    letterSpacing: 0.02px
  section-heading:
    fontFamily: Georgia, 'Times New Roman', serif
    fontSize: 20px
    fontWeight: '400'
    lineHeight: '1.4'
  chrome:
    fontFamily: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif
    fontSize: 13px
    fontWeight: '400'
    lineHeight: normal
  tab-label:
    fontFamily: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif
    fontSize: 12px
    fontWeight: '400'
    lineHeight: normal
  chapter-kicker:
    fontFamily: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif
    fontSize: 10px
    fontWeight: '400'
    lineHeight: normal
    letterSpacing: 1.7px
rounded:
  sm: 3px
  DEFAULT: 7px
  input: 9px
  popover: 12px
  shell: 13px
  glass-shell: 17px
spacing:
  control-gap: 10px
  text-gap: 16px
  section-gap: 32px
  page-gutter: 32px
  page-gutter-compact: 8px
---

# Design System: Bowser

Source-derived documentation of the current **visual mockups**, not a finalized production component library. The default frontmatter palette describes **Familiar / light**; prefixed tokens preserve the alternate directions and dark themes. Eight-digit hex values retain transparency; they are not opaque replacement colors. Semantic mappings such as `primary` are documentation aliases, not additional source CSS variables.

**Sources:** `index.html`, `mockups/styles.css`, `mockups/app.js`, and `mockups/README.md`. This is plain HTML, CSS custom properties, and vanilla JavaScript. There is no package manifest, framework, Tailwind configuration, external font dependency, or separate token library. This extraction reads source; it does not constitute a new visual or accessibility audit.

## 1. Visual Theme & Atmosphere

Bowser is a Bible-reading workspace that borrows the ordinary grammar of a modern browser: vertical tabs, a reference address bar, restrained window controls, and a quiet settings gear. It should feel immediately familiar, with Arc/Dia-like refinement rather than overt branding. Cool neutral surfaces, compact system typography, and soft elevation keep the surrounding interface subordinate to the scripture. There is no homepage, dashboard, promotional hero, colorful wallpaper, or AI assistant.

The reading experience is more spacious than its navigation. Large, regular-weight serif chapter titles and comfortably led paragraphs sit within a centered reading measure. Depth belongs to the browser frame and floating menus, not layers of nested content cards. In **Soft glass**, text rests directly on one translucent canvas: the former inner reading card is explicitly removed. **Quiet reading** shifts toward warmer, flatter, book-like surfaces; **Familiar** keeps a conventional browser frame. These remain three alternatives, not a selected final identity.

## 2. Color Palette & Roles

### Primary Foundation

| Role / source token | Familiar light | Familiar dark |
| :--- | :--- | :--- |
| Review background | **Soft neutral gray** `#e8e9e8` | **Soot gray** `#222527` |
| Browser canvas, `--canvas` | **Cool mist** `#e9ecee` | **Slate charcoal** `#2c3034` |
| Sidebar, `--side` | **Silver gray** `#e2e5e7` | **Deep graphite** `#272b2f` |
| Reading surface, `--paper` | **Veiled white** `#ffffff` at 82% | **Veiled ink** `#1d2023` at 92% |
| Input / menu, `--input` | **Near-solid white** `#ffffff` at 90% | **Raised charcoal** `#2d3135` at 94% |
| Hairline, `--line` | **Blue-black hairline** `#222b32` at 9% | **Pale slate hairline** `#e3ebf1` at 9% |

Variant foundations replace only the indicated roles; inherited text and hairline tokens remain shared.

| Direction | Light roles | Dark roles |
| :--- | :--- | :--- |
| Soft glass | **Clouded silver** canvas `#d9dee0`; transparent sidebar; **White glaze** page `#ffffff` at 24%; **Frosted white** address `#ffffff` at 47%; input/menu white at 77% | **Storm graphite** canvas `#333a3e`; transparent sidebar; **Bare white glaze** page `#ffffff03`; **Smoked glass** address `#1e2327` at 67%; **Lifted slate** input/menu `#32393e` at 90% |
| Quiet reading | **Warm stone** canvas `#efefec`; **Linen gray** sidebar `#eaeae6`; **Paper white** page `#fafaf7`; input/menu `#f6f6f2` | **Olive charcoal** canvas `#272925`; **Deep olive gray** sidebar `#252723`; **Forest-black paper** page `#1e211e`; input/menu `#282c26` |

Quiet reading's search field is transparent despite its input token; that token still supplies floating menus. Soft glass's article has no independent background, border, shadow, radius, or backdrop blur after the final cascade overrides.

### Accent & Interactive

- **Muted steel blue** `#647f99`: 2px keyboard-focus outline, offset 3px, on buttons and the translation selector. It is not a large brand accent or CTA fill.
- **Luminous white selection** `#ffffff` at 85% in Familiar light / 9% in dark. Soft glass increases selection to white at 67% / 10%. Quiet reading uses **Soft paper** `#f8f8f4` / **Olive slate** `#32362f`.
- **Pale hover wash** `#ffffff` at 40% in light / 4% in dark: generic button hover. No animation timing is declared.
- **Quiet sage edge** `#8a9185`: 2px inset active-tab edge in Quiet reading, replacing the small active dot.
- **Slate selection dot** `#869294`: 5px circular indicator present in the initial John tab fixture. It is not dynamically added to every selected tab.
- **Review controls only:** **Silver tray** `#dcdfdd`, **Porcelain selection** `#fafbf9`, **Sage state selection** `#d7dcd8`; dark equivalents **Ink tray** `#191d1f`, **Slate selection** `#383d40`, and **Deep sage selection** `#3a413d`. These belong to the mockup comparison UI, not the product.

### Typography & Text Hierarchy

- **Graphite ink** `#292c2f`: primary product text; **Pale silver ink** `#e0e2e3` in dark mode.
- **Cool secondary gray** `#71767b`: secondary labels, icons, shortcuts, and metadata; **Ash silver** `#999fa4` in dark mode.
- **Wordmark slate** `#858d94`: the small terminal dot in “bowser.”
- Review labels use related mid-grays (`#6c7173`, `#6b706f`, `#797e7a`, `#888e8a`, `#969c97`), consolidated here as **Review gray** rather than separate product tokens. Very quiet review labels are not a recommended body-text color.

### Functional States

No product success, warning, error, or info palette is defined. Do not invent one from decorative window controls. **Soft coral** `#f07872`, **Muted amber** `#e7bd65`, and **Soft leaf** `#7dbb83` are solely the 10px window traffic lights. Disabled translation options use native browser rendering; only KJV fixtures are loaded. No custom validation, loading, or error styling is implemented.

## 3. Typography Rules

### Hierarchy & Weights

**Functional face:** the local platform stack `-apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif`. It feels native, compact, and unceremonious. **Reading face:** `Georgia, "Times New Roman", serif`, a familiar literary serif rather than a decorative religious display face. No web fonts or font downloads are present.

| Use | Size / weight | Rhythm and character |
| :--- | :--- | :--- |
| Base chrome | 13px / 400 | Browser-default normal line height |
| Product wordmark | 26px / 650 | −1.4px tracking; Quiet reading changes to Georgia 28px / 400 |
| Chapter title, H1 | 44px / 400 | 1.1 line height, −1.5px tracking; Quiet reading uses 48px |
| Chapter kicker | 10px / 400 | Uppercase, 1.7px tracking; 12px below to title |
| Reading body | 18px / 400 | 1.95 line height, 0.02px tracking; Quiet reading uses 19px / 2 |
| Reading section, H2 | 20px / 400 | 1.4 line height; Quiet reading italicizes it |
| Verse number | 9px / 400 | System sans, line height 1, superscript, 7px right gap |
| Sidebar tab | 12px / 400 | Translation / resource subline 10px with 5px separation |
| Sidebar section label | 10px / 500 | 0.3px tracking |
| Address bar | 11px / 400 | Native translation select inherits the address typography |
| Search placeholder | 12px / 400 | Muted system sans; shortcut badge 10px |
| Search result title | 12px / 500 | Supporting result text 10px |
| Result group label | 8px / 400 | Uppercase with 1.3px tracking |
| Source note | 10px / 400 | 1.6 line height |
| Study-space current name | 11px / 500 | Category label 9px, 0.3px tracking |
| Study-space popover title | 12px / 600 | Supporting copy 10px / 1.6; option title 11px and counts 9px |
| Reading type-tool sample | 15px / 400 | Georgia “Aa” |
| Review title / caption | 20px / 650; 12px / 500 | Review title −0.8px tracking; descriptions 10px |

There are no active H3–H6 styles. Old CSS for a new-tab H1, eyebrow, and drop cap has no matching current content; do not regenerate these as part of the interface.

### Spacing Principles

The text rhythm is deliberately looser than the chrome: reading paragraphs end with 16px spacing, section headings have 27px above and 17px below, and chapter headers sit between roughly 30–43px of space. Type size, whitespace, and muted metadata create hierarchy before borders or containers do. Scripture in the fixtures uses a paragraph per verse, not a dense continuous text block.

On narrow screens, body text becomes 16px; Familiar and Soft glass retain 1.9 line height, while Quiet reading retains its more-specific 2. Chapter titles become 34px, or 36px in Quiet reading. Section headings become 18px except Quiet reading's more-specific 20px. Tab labels become 11px and sublines 9px. Several metadata labels shrink to 8–9px; this documents the mockup, not an accessibility endorsement.

## 4. Component Stylings

### Buttons

Buttons are mostly ghost controls: inherited text color, no default border or fill, and a translucent hover wash. New-tab actions have a 7px radius and 11px × 10px padding. Tab rows have a minimum height of 40px and 11px × 13px padding. Their selected state is a pale surface, not a saturated accent. Soft glass uses rounder 9px tabs; Quiet reading tightens them to 3px with the inset selection edge. Native focus rings are supplemented on buttons and selects with the steel-blue outline. No transition or motion system is defined.

### Cards & Reading Surfaces

- **Familiar:** 13px outer frame and 8px page radius; fine borders; a two-part ambient frame shadow (`0 20px 50px -24px #1c273e40` plus `0 2px 8px #1c273e0a`). The page is the reading surface, not a collection of cards.
- **Soft glass:** 17px frame, 12px translucent page, 20px address radius, 13px search radius. A soft page shadow and fine white border establish depth. Crucially, the article itself is transparent and completely unboxed in both themes. The glass effect comes from translucent surfaces, not a blurred reading card.
- **Quiet reading:** 9px frame, square inner page, minimal boundaries and transparent, unshadowed search field with 5px corners.
- **Menus:** 10px tab-menu / 12px study-space-menu corners; 1px hairline border; 24px backdrop blur; shadow `0 12px 40px #0002, 0 2px 7px #0001`. These floating layers may be elevated even when the reading surface is flat.

### Navigation

Vertical, text-first tabs are the default at every width. “Pinned” and “Open tabs” are separated by a quiet rule. Tabs represent Bible passages and commentaries; they do not receive default resource icons. Optional user emoji assignment is represented only by the context-menu example. Hover can expose a close glyph on the original open-tab fixtures; the demo moves existing nodes between groups rather than implementing a full tab system.

The top toolbar places back/forward controls to the left, the current reference and translation selector in the address region, then split-view and settings gear to the right. The reading tools may still include an ellipsis; it is the **app toolbar's** former ellipsis that has been replaced by the gear. Translation is not repeated above the chapter. A small source note at the end and sidebar resource sublines remain distinct from that removed heading label.

The bottom-left anchor is a **study-space switcher**, never a user avatar or account profile. Its two-line label shows “Study space” and the current study. The popover lists studies, muted pinned/open tab counts, a checkmark for selection, and “New study space.” Spaces conceptually own tabs, pins, and notes; only fixture tabs and temporary space creation are implemented. Notes have no editor or separate visual component yet.

### Inputs & Forms

The translation control is a labeled native select, visually transparent within the address bar, with a maximum width of 190px (90px on compact screens). Alternatives are disabled and explicitly marked “not loaded.” The commentary page instead displays the commentary resource in the address; new tabs hide the translation select.

Search examples are **styled static containers**, not functional inputs: muted placeholder, 16px outline search icon, hairline border, 9px corners, and 15px × 17px padding in Familiar. New-tab search is roomier at 20px × 18px. Keyboard badges use a tiny rounded border and faint wash; displayed shortcuts do not establish working shortcut handlers.

The create-space form is real HTML used only for the in-memory demo. It has a visible 10px label, a lightly bordered 6px input wrapper, an 11px text field, and a compact arrow submit button. A 9px note states that previews are not saved on reload. Do not imply persistence or backend validation.

### Bible Reading & New-Tab States

Reading pages center the chapter, section headings, small superscript verse numbers, and generous serif text inside a controlled measure. The content scrolls independently of the toolbar. Since the Browser UI Refresh (#12), header and footer are one chrome surface: the address is dropdowns and the search omnibox lives in the bar (top on desktop, bottom on mobile); chapter chevrons float at the page corners, and the mobile sidebar button floats at the reading page's top-left, opening the sidebar as a drawer-width overlay.

The new-tab state centers a small search composition, not a homepage: search, short example queries, and understated reference/full-text sample result groups. **No large title or subtitle.** The new-tab state has no bar at all: Favourites and Theme sit top-right and a Tabs FAB floats bottom-right.

Inline SVG icons share a 24-unit viewbox, no fill, 1.5-unit stroke, and rounded caps/joins. Default display size is 17px; toolbar icons are 15px, reading tools 14px, and minor indicators 10–13px. There is no image-based product art or embedded reference screenshot.

## 5. Layout Principles

### Grid & Structure

The app shell is a horizontal flex layout: fixed-width sidebar plus flexible page. The page is a vertical flex stack: fixed toolbar, independently scrollable reading body, and non-shrinking search area. The new-tab composition uses centered grid alignment. There is no multi-card dashboard grid.

| Direction | Desktop sidebar | Reading measure | Toolbar |
| :--- | :--- | :--- | :--- |
| Familiar | 225px | Up to 700px, normally with 50px side clearance | 51px |
| Soft glass | 240px | Up to 760px outer measure, including 44px padding on each side: 672px text maximum | 54px |
| Quiet reading | 205px | Up to 650px | 57px |

Familiar bottom search aligns to 700px, Soft glass to 672px, and Quiet reading to 650px. The new-tab search composition is at most 560px wide. Study-space popovers are 286px wide, limited to viewport width minus 32px and a height of 480px or 75% of the viewport, whichever is smaller. They anchor above the bottom-left switcher on desktop, with a fixed-position fallback; on small screens they sit 16px from the left and 20px from the bottom.

### Whitespace Strategy

Spacing is hand-tuned, **not a declared 4px or 8px token grid**. Recurrent 8/10/12/16/24/32px intervals coexist with optical values such as 17/19/27/53px. Preserve the contrast between compact navigation and generous reading space rather than imposing an invented uniform scale.

The outer review has 32px desktop gutters; the browser has an 8px inset around the page (10px in Soft glass, none in Quiet reading). Familiar reading content begins with 53px top padding, Soft glass with 40px internal top padding plus its 12px outer margin, and Quiet reading with 42px top padding. The study-space switcher is pushed to the sidebar bottom through flexible remaining space.

### Alignment & Visual Balance

Use left-aligned reading copy and centered content measures. Chapter navigation sits to the right of the chapter title; small typography controls occupy a quiet row above it. Reference/translation information stays in the toolbar, not another overline. Maintain the sidebar as the primary navigation anchor and keep the new-tab search centered within the **page**, not the whole app including the sidebar.

The review header, direction selector, explanatory footer, and fixture-state controls sit **outside** the product shell. They are comparison tools and should be omitted when generating an actual Bowser product screen.

### Responsive Behavior & Touch

Desktop-first CSS uses three breakpoints:

- **At least 1600px:** presentation width caps at 1720px; review chrome caps at 1736px. Familiar reading top padding grows to 65px; variant-specific padding remains more specific.
- **At most 1100px:** outer gutters reduce to 20px; Familiar sidebar becomes 200px and Soft glass 210px. Quiet reading retains 205px due to selector specificity. Toolbar gaps and padding tighten; minor review labels disappear.
- **At most 700px:** all sidebars become 137px; no hamburger, drawer, or bottom navigation is introduced. The mockup frame uses a fixed 680px height, rather than a production mobile viewport-height strategy. Outer gutters become 8px. Reading gutters narrow, shortcuts disappear, settings gear stays visible, and split-view is hidden. Toolbar is 46px in Familiar; Soft glass and Quiet reading retain their more-specific 54px and 57px heights. Study labels and controls shrink; the review footer stacks.

Compact reading width is the available page minus 30px in Familiar/Quiet reading. Soft glass uses available width minus 16px with 13px internal padding. There is no globally enforced 44px touch-target rule, no comprehensive screen-reader interaction system, and no custom reduced-motion rule (there are no declared animations). Carry these forward as implementation gaps, not verified accessibility properties.

The review shell's desktop height is viewport height minus 190px, constrained between 580px and 1100px. Those measurements reserve room for the comparison UI; they should not be copied blindly into the future product shell.

## 6. Design System Notes for Stitch Generation

### Language to Use

“A familiar modern browser for reading the Bible. Vertical text-only tabs, cool neutral glass, subtle elevation, generous literary serif reading text, compact native-looking controls. Minimal, quiet, and immediately understandable. One readable canvas, not nested cards.”

Choose **one named direction** per generated screen. Familiar is the source default, not proof of a final product decision. Soft glass is the direction with the user's explicit unboxed-glass refinement; Quiet reading is the warmer editorial alternative.

### Color References

- Familiar light: **Cool mist** `#e9ecee`, **Silver gray** `#e2e5e7`, **Graphite ink** `#292c2f`, **Cool secondary gray** `#71767b`.
- Soft glass light: **Clouded silver** `#d9dee0`, **White glaze** `#ffffff` at 24%, **Graphite ink** `#292c2f`. Text has no separate surface.
- Familiar dark: **Slate charcoal** `#2c3034`, **Deep graphite** `#272b2f`, **Pale silver ink** `#e0e2e3`.
- Soft glass dark: **Storm graphite** `#333a3e`, a near-transparent white page glaze, and **Pale silver ink** `#e0e2e3`. Do not introduce a black inner reading card.
- Quiet reading light/dark: **Paper white** `#fafaf7` / **Forest-black paper** `#1e211e`, with **Linen gray** `#eaeae6` / **Deep olive gray** `#252723` sidebars.
- All directions: reserve **Muted steel blue** `#647f99` for quiet focus indication, not conspicuous primary branding.

### Component Prompts

1. **Reading screen:** “Create Bowser's Soft glass Bible-reading screen. Use a cool silver browser shell, a vertical rail with readable pinned and open passage tabs, and a top address showing John 1 plus a compact translation selector. Set Georgia scripture around 18px in a roughly 672px readable measure. Rest text directly on one translucent glass canvas—no inner card. Keep a standalone search field at the bottom of the page and a study-space switcher at the bottom-left. App settings are a top-right gear.”
2. **New tab:** “Use the same Bowser shell and vertical rail. Center a restrained passage-or-text search field in the page with tiny example queries and quiet reference/search result groups below. No title, subtitle, welcome message, homepage, dashboard, or additional bottom search. Use neutral light or charcoal dark surfaces, never colorful wallpaper.”
3. **Study spaces:** “Show the bottom-left study-space selector open above its anchor. Use a compact softly elevated translucent menu, study names with muted pinned/open tab counts, a checkmark on the selected study, and a simple New study space action. Explain discreetly that spaces group tabs, pins, and notes. Do not introduce an avatar, account profile, or a notes editor that has not been designed.”

### Incremental Iteration

- Preserve the same navigation/content structure when comparing directions; change material, typography, and density deliberately rather than recoloring an unrelated layout.
- Never restore the removed new-tab title/subtitle, translation overline, profile avatar, search status captions, or Soft glass inner card—even though obsolete CSS selectors for some remain in the source.
- Keep a visible translation selector in the address bar on Bible pages; distinguish a commentary's resource name from a translation.
- Treat optional tab emoji, pinning, settings, and search as product concepts, not implemented behavior. A displayed shortcut is illustrative. The demo's spaces are in memory and do not store notes.
- Use public-domain KJV fixtures as currently supplied. The commentary text is explicitly illustrative, not quoted Matthew Henry material. Do not substitute another translation label over unchanged KJV text.
- Reference images in `design-ideas/` inform browser familiarity only. They are not licensed embedded assets or a requirement to copy their branded colors.
- Do not infer custom status colors, production touch sizing, accessibility compliance, or persistence from these mockups. Address those separately during implementation.
