import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart' hide Tab;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/bible_db.dart';
import '../../models/search_suggestion.dart';
import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/layout.dart';
import '../widgets/icons/asset_icon.dart';
import '../widgets/quiet_icon_button.dart';
import '../widgets/shortcut_hint.dart';
import '../widgets/suggestion_list.dart';
import '../widgets/tab_title.dart';
import 'theme_toggle.dart';

/// Shared height for all bordered controls in the browser bar
/// (translation dropdown, address pill, narrow reference chip, and
/// search field) so every control aligns to one crisp horizontal band
/// (issue #12 review).
const double _barControlHeight = 38;

/// Shared bordered container for every bar control (translation dropdown,
/// address pill, narrow reference chip, and search field), guaranteeing
/// identical height, fill, border, and corner radius.
class _BarControlContainer extends StatelessWidget {
  const _BarControlContainer({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.focused = false,
    this.expand = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool focused;

  /// True for controls that fill their parent width (search field); false
  /// hugs the child horizontally so popovers do not stretch to screen width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return Container(
      height: _barControlHeight,
      alignment: expand ? Alignment.center : null,
      padding: padding,
      decoration: BoxDecoration(
        color: p.popover,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: focused ? p.ring : p.border),
      ),
      child: expand ? child : Center(widthFactor: 1, child: child),
    );
  }
}

/// The unified browser bar (issue #12): one chrome surface replacing the
/// old header toolbar + reading-page footer search.
///
/// Wide (>1100px main width): sidebar toggle, history arrows, segmented
/// reference address (translation / book / chapter dropdowns), the omnibox
/// search filling the remaining width, right-panel toggle, theme.
///
/// Narrow (701–1100): a compact reference chip (opens the pickers) and an
/// overflow drop-up holding the panel/theme controls.
///
/// Mobile (≤700) reuses this bar at the top for now; Phase 6 moves it to a
/// bottom row. The new-tab page drops the bar entirely in Phase 7.
///
/// The address is dropdowns, never typed into; the search field is the
/// only editable field in the bar. Cmd/Ctrl+L focuses it (see
/// [searchFocusRequestProvider]).
class BrowserBar extends ConsumerStatefulWidget {
  const BrowserBar({
    super.key,
    required this.compact,
    required this.onToggleSidebar,
    required this.sidebarVisible,
  });

  /// ≤700px layout (no history arrows).
  final bool compact;
  final VoidCallback onToggleSidebar;
  final bool sidebarVisible;

  @override
  ConsumerState<BrowserBar> createState() => _BrowserBarState();
}

class _BrowserBarState extends ConsumerState<BrowserBar> {
  final _chipPopover = ShadPopoverController();
  final _overflowPopover = ShadPopoverController();

  @override
  void dispose() {
    _chipPopover.dispose();
    _overflowPopover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 1100;
        final p = ShadTheme.of(context).colorScheme;
        final canBack = ref.watch(
          studySessionProvider.select(
            (library) => library.space.activeTab?.canBack ?? false,
          ),
        );
        final canForward = ref.watch(
          studySessionProvider.select(
            (library) => library.space.activeTab?.canForward ?? false,
          ),
        );
        final panelOpen = ref.watch(
          activePanelProvider.select((request) => request != null),
        );
        final panelKey = ref.watch(
          activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
        );

        final leading = <Widget>[
          QuietIconButton(
            label: widget.compact
                ? 'Open study panel'
                : widget.sidebarVisible
                ? 'Hide sidebar'
                : 'Show sidebar',
            onPressed: widget.onToggleSidebar,
            icon: AssetIcon(
              'assets/icons/sidebar.svg',
              color: p.mutedForeground,
              size: 18,
            ),
          ),
          if (!widget.compact) ...[
            QuietIconButton(
              label: 'Back',
              icon: const Icon(Icons.arrow_back, size: 16),
              onPressed: canBack
                  ? () => ref.read(studySessionProvider.notifier).back()
                  : null,
            ),
            QuietIconButton(
              label: 'Forward',
              icon: const Icon(Icons.arrow_forward, size: 16),
              onPressed: canForward
                  ? () => ref.read(studySessionProvider.notifier).forward()
                  : null,
            ),
          ],
        ];

        final trailingWide = <Widget>[
          QuietIconButton(
            label: panelOpen ? 'Close panel' : 'Open panel',
            onPressed: () =>
                ref.read(tabPanelProvider.notifier).toggle(panelKey),
            icon: Transform(
              transform: Matrix4.diagonal3Values(-1, 1, 1),
              alignment: Alignment.center,
              child: AssetIcon(
                'assets/icons/sidebar.svg',
                color: p.mutedForeground,
                size: 18,
              ),
            ),
          ),
          const ThemeToggleButton(),
        ];

        return SizedBox(
          height: ReadingLayout.toolbarHeight(widget.compact),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.compact ? 6 : 24),
            child: Row(
              children: [
                ...leading,
                const SizedBox(width: 8),
                // Desktop (wide + narrow): translation gets its own
                // inline control so it can change without opening the
                // reference pickers (issue #12 review).
                if (!widget.compact) ...[
                  const TranslationControl(),
                  const SizedBox(width: 8),
                ],
                if (wide)
                  const AddressPill(includeTranslation: false)
                else
                  _ReferenceChip(popover: _chipPopover),
                const SizedBox(width: 10),
                Expanded(
                  child: ReadingSearchField(
                    key: const ValueKey('browser-search-field'),
                    compact: widget.compact,
                  ),
                ),
                if (wide || widget.compact)
                  ...trailingWide
                else ...[
                  _OverflowButton(popover: _overflowPopover),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The wide address pill: translation (optionally), book and chapter
/// dropdowns in one bordered segment control. There is deliberately no
/// verse segment — verse references are typed in the search omnibox
/// (issue #12 review).
///
/// Book-then-chapter flow (issue #12 review): picking a book does NOT
/// navigate. It stages that book as pending and immediately opens the
/// chapter selector; only choosing a chapter calls `goToReference`.
/// Dismissing the chapter menu abandons the pending book.
///
/// On the desktop bar the translation lives in its own inline control
/// ([TranslationControl]) so it can be changed without opening this
/// pill; [includeTranslation] keeps it inside the pill for the narrow
/// chip popover and the mobile picker sheet.
class AddressPill extends ConsumerStatefulWidget {
  const AddressPill({super.key, this.includeTranslation = true});
  final bool includeTranslation;

  @override
  ConsumerState<AddressPill> createState() => _AddressPillState();
}

class _AddressPillState extends ConsumerState<AddressPill> {
  final _chapterPopover = ShadPopoverController();

  /// Book staged by the book dropdown, awaiting a chapter choice.
  String? _pendingBookId;

  @override
  void initState() {
    super.initState();
    _chapterPopover.addListener(_onChapterPopoverToggle);
  }

  @override
  void dispose() {
    _chapterPopover.removeListener(_onChapterPopoverToggle);
    _chapterPopover.dispose();
    super.dispose();
  }

  /// Abandoning the chapter menu (tap outside / Escape — anything that
  /// closes it without a selection clearing [_pendingBookId] first)
  /// drops the staged book.
  void _onChapterPopoverToggle() {
    if (!_chapterPopover.isOpen && _pendingBookId != null && mounted) {
      setState(() => _pendingBookId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final anchor = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab,
      ),
    );
    final location = anchor?.location;
    final isBible =
        anchor != null && anchor.kind == StudyTabKind.bible && location != null;

    if (anchor == null) {
      return _pillShell(
        p,
        Text(
          'New tab',
          style: TextStyle(fontSize: 11, color: p.mutedForeground),
        ),
      );
    }
    if (!isBible) {
      return _pillShell(
        p,
        Text(
          'Matthew Henry’s Commentary',
          style: TextStyle(fontSize: 11, color: p.mutedForeground),
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    final shelf = ref.watch(bookshelfForProvider(anchor.resourceId)).value;
    final bookId = location.bookId;
    final chapter = location.chapter;
    final session = ref.read(studySessionProvider.notifier);

    // The staged book drives the chapter segment until a chapter is
    // chosen (or the menu is dismissed, which clears it above).
    final pending = _pendingBookId;
    final effectiveBookId = (pending != null && shelf?.byId(pending) != null)
        ? pending
        : bookId;
    final effectiveChapters = shelf?.chapters(effectiveBookId) ?? const <int>[];
    final effectiveChapter = effectiveBookId == bookId
        ? chapter
        : (effectiveChapters.isNotEmpty ? effectiveChapters.first : chapter);
    final chaptersLabelBook = shelf?.byId(effectiveBookId);

    return _pillShell(
      p,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.includeTranslation) ...[
            SizedBox(width: 76, child: _TranslationSegment()),
            _divider(p),
          ],
          SizedBox(
            width: 122,
            child: _segment<String>(
              width: 122,
              // Keyed by value so navigation (history, chevrons, another
              // dropdown) re-seeds the trigger label immediately.
              key: ValueKey('book-$effectiveBookId'),
              value: effectiveBookId,
              label: chaptersLabelBook?.name ?? effectiveBookId,
              options: [
                for (final book in shelf?.books ?? const <Book>[])
                  if ((shelf?.chapters(book.id).isNotEmpty) ?? false)
                    (value: book.id, label: book.name),
              ],
              enabled: shelf != null,
              onChanged: (id) {
                if (id == bookId) {
                  setState(() => _pendingBookId = null);
                  return;
                }
                // Stage the book, then open the chapter selector. No
                // navigation happens until a chapter is chosen.
                setState(() => _pendingBookId = id);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _chapterPopover.show();
                });
              },
            ),
          ),
          _divider(p),
          SizedBox(
            width: 64,
            child: _segment<int>(
              width: 64,
              key: ValueKey('chapter-$effectiveBookId-$effectiveChapter'),
              value: effectiveChapter,
              label: '$effectiveChapter',
              options: [
                for (final c in effectiveChapters) (value: c, label: '$c'),
              ],
              enabled: shelf != null,
              popoverController: _chapterPopover,
              onChanged: (c) {
                // Clear pending *before* the popover-close listener runs
                // so it does not fight the navigation.
                setState(() => _pendingBookId = null);
                session.goToReference(bookId: effectiveBookId, chapter: c);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillShell(ShadColorScheme p, Widget child) {
    return _BarControlContainer(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: child,
    );
  }

  Widget _divider(ShadColorScheme p) => Container(
    width: 1,
    height: 16,
    margin: const EdgeInsets.symmetric(horizontal: 2),
    color: p.border,
  );

  /// One dropdown segment. [options] are (value, label) pairs; the trigger
  /// is bare text + a centred chevron (the chevron alignment is the
  /// `Address Segment` component's counter-axis centring). Option text
  /// carries an explicit foreground colour — uncoloured option text
  /// rendered white-on-white in the light theme (issue #12 review).
  Widget _segment<T>({
    required Key key,
    required T value,
    required String label,
    required List<({T value, String label})> options,
    required bool enabled,
    required double width,
    required ValueChanged<T> onChanged,
    ShadPopoverController? popoverController,
  }) {
    return Builder(
      builder: (context) {
        final p = ShadTheme.of(context).colorScheme;
        const transparent = ShadDecoration(
          border: ShadBorder.none,
          focusedBorder: ShadBorder.none,
          secondaryBorder: ShadBorder.none,
          secondaryFocusedBorder: ShadBorder.none,
        );
        return ShadSelect<T>(
          key: key,
          initialValue: value,
          // The options menu is exactly as wide as this segment box
          // (issue #12 review): without maxWidth it sizes to the
          // widest option and overflows the trigger.
          minWidth: width,
          maxWidth: width,
          popoverController: popoverController,
          enabled: enabled && options.length > 1,
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
          decoration: transparent,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          selectedOptionBuilder: (context, v) => Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.foreground),
          ),
          trailing: Icon(
            Icons.keyboard_arrow_down,
            size: 13,
            color: p.mutedForeground,
          ),
          options: [
            for (final o in options)
              ShadOption<T>(
                value: o.value,
                selectedIcon: Icon(
                  Icons.check,
                  size: 14,
                  color: p.mutedForeground,
                ),
                child: Text(
                  o.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.foreground),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The standalone translation control sitting inline in the desktop bar
/// (issue #12 review), so the translation can change without opening
/// the reference pill. Same bordered segment styling as the pill.
class TranslationControl extends StatelessWidget {
  const TranslationControl({super.key});

  @override
  Widget build(BuildContext context) {
    return _BarControlContainer(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(width: 76, child: _TranslationSegment()),
    );
  }
}

/// The translation segment of [AddressPill]. Mirrors the old
/// TranslationSelector behaviour (installed ids, page's own translation,
/// switch re-anchors the tab) with pill-appropriate padding.
class _TranslationSegment extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final installed = ref.watch(installedTranslationsProvider);
    final activeTabResource = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab.resourceId,
      ),
    );
    final current = activeTabResource ?? ref.watch(activeTranslationIdProvider);
    const transparent = ShadDecoration(
      border: ShadBorder.none,
      focusedBorder: ShadBorder.none,
      secondaryBorder: ShadBorder.none,
      secondaryFocusedBorder: ShadBorder.none,
    );
    return ShadSelect<String>(
      key: ValueKey('translation-$current'),
      minWidth: 76,
      maxWidth: 76,
      initialValue: current,
      enabled: installed.length > 1,
      onChanged: (id) {
        if (id != null) {
          ref.read(studySessionProvider.notifier).switchTranslation(id);
        }
      },
      decoration: transparent,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      selectedOptionBuilder: (context, value) => Text(
        value.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, color: p.mutedForeground),
      ),
      trailing: Icon(
        Icons.keyboard_arrow_down,
        size: 13,
        color: p.mutedForeground,
      ),
      options: [
        for (final id in installed)
          ShadOption<String>(
            value: id,
            selectedIcon: Icon(Icons.check, size: 14, color: p.mutedForeground),
            child: Text(
              id.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.foreground),
            ),
          ),
      ],
    );
  }
}

/// Narrow-bar reference chip: names the current chapter and opens the
/// full [AddressPill] pickers in a popover below the bar.
class _ReferenceChip extends ConsumerWidget {
  const _ReferenceChip({required this.popover});
  final ShadPopoverController popover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final anchor = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab,
      ),
    );
    final label = anchor == null
        ? 'New tab'
        : chapterTitleOf(anchor.title, anchor.resourceId);
    return ShadPopover(
      controller: popover,
      padding: EdgeInsets.zero,
      decoration: ShadDecoration(
        color: p.popover,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.border, width: 1),
          radius: BorderRadius.circular(10),
        ),
      ),
      popover: (context) => const Padding(
        padding: EdgeInsets.all(8),
        child: AddressPill(includeTranslation: false),
      ),
      child: _BarControlContainer(
        child: ShadButton.ghost(
          onPressed: () => popover.toggle(),
          height: _barControlHeight - 2,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          foregroundColor: p.foreground,
          decoration: const ShadDecoration(
            border: ShadBorder.none,
            focusedBorder: ShadBorder.none,
            secondaryBorder: ShadBorder.none,
            secondaryFocusedBorder: ShadBorder.none,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down,
                size: 13,
                color: p.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Narrow-bar overflow: right-panel toggle and theme in a drop-down card.
class _OverflowButton extends ConsumerWidget {
  const _OverflowButton({required this.popover});
  final ShadPopoverController popover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final panelOpen = ref.watch(
      activePanelProvider.select((request) => request != null),
    );
    final panelKey = ref.watch(
      activeTabProvider.select((tab) => tab?.uuid ?? newTabPanelKey),
    );
    return ShadPopover(
      controller: popover,
      padding: EdgeInsets.zero,
      decoration: ShadDecoration(
        color: p.popover,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.border, width: 1),
          radius: BorderRadius.circular(10),
        ),
      ),
      popover: (context) => SizedBox(
        width: 220,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _menuRow(
              context,
              icon: Icons.view_sidebar_outlined,
              label: panelOpen ? 'Close panel' : 'Open panel',
              onTap: () {
                popover.hide();
                ref.read(tabPanelProvider.notifier).toggle(panelKey);
              },
            ),
            _menuRow(
              context,
              icon: Icons.light_mode_outlined,
              label: 'Theme',
              onTap: () {
                popover.hide();
                ref.read(themeSettingProvider.notifier).cycle();
              },
            ),
          ],
        ),
      ),
      child: QuietIconButton(
        label: 'More controls',
        icon: const Icon(Icons.more_horiz, size: 18),
        onPressed: () => popover.toggle(),
      ),
    );
  }

  Widget _menuRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final p = ShadTheme.of(context).colorScheme;
    return ShadButton.ghost(
      onPressed: onTap,
      expands: true,
      height: 0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      foregroundColor: p.foreground,
      child: Row(
        children: [
          Icon(icon, size: 16, color: p.mutedForeground),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

/// The omnibox: the only typed field in the bar. Reference completions
/// and keyword hits both land here (`searchSuggestionsProvider` already
/// merges them). Results render in an overlay anchored under the
/// field, exactly as wide as the field, with no scrim.
///
/// The field starts blank (the address dropdowns already name the
/// current reference). Cmd/Ctrl+L focuses it; the menu shows on focus
/// gain and hides on submit/Escape/outside tap — never bound to focus
/// loss alone, or a row under the pointer could unmount mid-press.
class ReadingSearchField extends ConsumerStatefulWidget {
  const ReadingSearchField({
    super.key,
    required this.compact,
    this.opensAbove = false,
  });
  final bool compact;

  /// Mobile bottom bar: results open upward instead of downward.
  final bool opensAbove;

  @override
  ConsumerState<ReadingSearchField> createState() => _ReadingSearchFieldState();
}

class _ReadingSearchFieldState extends ConsumerState<ReadingSearchField> {
  static const _debounceDuration = Duration(milliseconds: 125);

  final _controller = TextEditingController();
  final _focus = FocusNode();

  // The results menu is an OverlayPortal anchored to the field, NOT a
  // ShadPopover: ShadPopover requests focus for its internal node on
  // open, stealing it from this input (typing, Escape and the reading
  // page's arrow keys all broke — issue #12 review). The portal leaves
  // focus entirely with the field.
  final _layerLink = LayerLink();
  final _overlayController = OverlayPortalController();
  bool _menuOpen = false;

  /// Assigned in initState: `ref` is unsafe to use inside dispose().
  late final NavMenuOpenState _navMenu;

  Timer? _debounceTimer;
  String _debouncedQuery = '';
  int _highlight = 0;
  bool _pointerMoved = false;
  double _fieldWidth = 320;
  bool _programmatic = false;

  @override
  void initState() {
    super.initState();
    _navMenu = ref.read(navMenuOpenProvider.notifier);
    _controller.addListener(_onText);
    _focus.addListener(_onFocus);
    // Cmd/Ctrl+L: whoever bumped the counter owns focus. Listen manually
    // so it works even while the field already has focus (re-select).
    ref.listenManual<int>(searchFocusRequestProvider, (prev, next) {
      if (prev != next) _focusAndOpen();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.removeListener(_onText);
    _focus.removeListener(_onFocus);
    if (_menuOpen) _navMenu.setOpen(false);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _isDebouncing =>
      _controller.text.isNotEmpty && _debouncedQuery != _controller.text;

  List<SearchSuggestion> get _selectable {
    if (_isDebouncing) return const <SearchSuggestion>[];
    return (ref.read(searchSuggestionsProvider(_debouncedQuery)).value ??
            const <SearchSuggestion>[])
        .where((row) => row.anchor != null)
        .toList();
  }

  void _onFocus() {
    if (!_focus.hasFocus) return;
    _focusAndOpen();
  }

  /// Focuses (if needed) and opens the results menu. The field is left
  /// blank on purpose (issue #12 review): the book/chapter dropdowns
  /// already name the current reference, and this omnibox is for
  /// searching for *new* things. Any existing text is selected so typing
  /// overwrites it. Focus is requested synchronously, so Cmd/Ctrl+L
  /// never feels swallowed.
  void _focusAndOpen() {
    if (!_focus.hasFocus) _focus.requestFocus();
    if (_controller.text.isNotEmpty) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
    _debouncedQuery = _controller.text;
    _highlight = 0;
    _pointerMoved = false;
    if (mounted) setState(() {});
    _showMenu();
  }

  /// Shows the results overlay and marks nav menus open (the reading
  /// page's arrow handler stands down while this is true). Every close
  /// path goes through [_closePopover], so the flag cannot stick —
  /// sticking was what killed the arrow keys (issue #12 review).
  void _showMenu() {
    if (!mounted) return;
    if (!_menuOpen) setState(() => _menuOpen = true);
    if (!_overlayController.isShowing) _overlayController.show();
    ref.read(navMenuOpenProvider.notifier).setOpen(true);
  }

  void _closePopover() {
    if (_overlayController.isShowing) _overlayController.hide();
    if (mounted && _menuOpen) setState(() => _menuOpen = false);
    if (mounted) ref.read(navMenuOpenProvider.notifier).setOpen(false);
  }

  void _onText() {
    if (_programmatic) return;
    _highlight = 0;
    _pointerMoved = false;
    final text = _controller.text;
    if (text.isEmpty) {
      _debounceTimer?.cancel();
      _debouncedQuery = '';
      setState(() {});
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (!mounted) return;
      setState(() {
        _debouncedQuery = text;
        _highlight = 0;
        _pointerMoved = false;
      });
    });
    setState(() {});
  }

  Future<void> _onSubmitted(String value) async {
    _debounceTimer?.cancel();
    if (_debouncedQuery != value) {
      _debouncedQuery = value;
      setState(() {});
    }
    try {
      final rows = await ref.read(searchSuggestionsProvider(value).future);
      final selectable = rows.where((row) => row.anchor != null).toList();
      if (selectable.isNotEmpty) {
        _choose(selectable[min(_highlight, selectable.length - 1)]);
      }
    } catch (_) {
      // Nothing valid resolved; keep the popover up for correction.
    }
  }

  /// The bar's choice semantics: take over the active tab (history push),
  /// or open a new tab when there is none. Verse choices also open the
  /// verse panel, mirroring the old overlay/inline behaviour.
  void _choose(SearchSuggestion suggestion) {
    final anchor = suggestion.anchor;
    _closePopover();
    if (anchor == null) return;
    ref.read(studySessionProvider.notifier).overrideActiveTab(anchor);
    _programmatic = true;
    _controller.clear();
    _programmatic = false;
    _debouncedQuery = '';
    _focus.unfocus();
    if (mounted) setState(() {});
    final verse = anchor.location?.verse;
    if (verse != null && verse > 1) {
      final tab = ref.read(activeTabProvider);
      if (tab != null) {
        ref.read(tabPanelProvider.notifier).open(tab.uuid, const VersePanel());
      }
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _closePopover();
      _focus.unfocus();
      return KeyEventResult.handled;
    }
    final count = _selectable.length;
    if (count == 0) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _highlight = (_highlight + 1) % count);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _highlight = (_highlight - 1 + count) % count);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final compact = widget.compact;
    final suggestions = _isDebouncing
        ? const <SearchSuggestion>[]
        : (ref
                  .watch(searchSuggestionsProvider(_debouncedQuery))
                  .unwrapPrevious()
                  .value ??
              const <SearchSuggestion>[]);
    final selectable = suggestions.where((row) => row.anchor != null).length;
    if (_highlight >= selectable) _highlight = 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        _fieldWidth = constraints.maxWidth;
        final focused = _focus.hasFocus;
        const transparentInput = ShadDecoration(
          border: ShadBorder.none,
          focusedBorder: ShadBorder.none,
          secondaryBorder: ShadBorder.none,
          secondaryFocusedBorder: ShadBorder.none,
          disableSecondaryBorder: true,
        );
        return Focus(
          canRequestFocus: false,
          onKeyEvent: _handleKey,
          child: Listener(
            onPointerMove: (_) => _pointerMoved = true,
            child: CompositedTransformTarget(
              link: _layerLink,
              child: OverlayPortal(
                controller: _overlayController,
                overlayChildBuilder: (overlayContext) {
                  if (!_menuOpen) return const SizedBox.shrink();
                  return Stack(
                    children: [
                      // Tap-outside barrier: closes the menu (and clears
                      // navMenuOpen via _closePopover).
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _closePopover,
                          child: const SizedBox.shrink(),
                        ),
                      ),
                      CompositedTransformFollower(
                        link: _layerLink,
                        targetAnchor: widget.opensAbove
                            ? Alignment.topLeft
                            : Alignment.bottomLeft,
                        followerAnchor: widget.opensAbove
                            ? Alignment.bottomLeft
                            : Alignment.topLeft,
                        offset: widget.opensAbove
                            ? const Offset(0, -4)
                            : const Offset(0, 4),
                        // Exactly as wide as the field (issue #12
                        // review): fixed-width box, padding inside it.
                        // No Align here: it inflates the follower to
                        // full overlay height and breaks the upward
                        // (mobile) anchor.
                        child: SizedBox(
                          width: _fieldWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              color: p.popover,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: p.border),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 420,
                                ),
                                child: SingleChildScrollView(
                                  child: SuggestionList(
                                    suggestions: suggestions,
                                    highlight: _highlight,
                                    compact: true,
                                    onSelect: _choose,
                                    onHover: (index) {
                                      if (!_pointerMoved) return;
                                      setState(() => _highlight = index);
                                    },
                                    emptyHint: _debouncedQuery.isEmpty
                                        ? 'Try John 1:1   or   “in the beginning”'
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
                child: _BarControlContainer(
                  focused: focused,
                  expand: true,
                  child: ShadInput(
                    key: const ValueKey('browser-search-field-input'),
                    controller: _controller,
                    focusNode: _focus,
                    onSubmitted: _onSubmitted,
                    style: TextStyle(
                      fontSize: compact ? 10 : 12,
                      height: 1.5,
                      color: p.foreground,
                    ),
                    cursorColor: p.mutedForeground,
                    placeholder: Text(
                      'Go to a passage or search your books',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 10 : 12,
                        height: 1.5,
                        color: p.mutedForeground,
                      ),
                    ),
                    leading: Icon(
                      Icons.search,
                      size: compact ? 15 : 18,
                      color: focused ? p.foreground : p.mutedForeground,
                    ),
                    trailing: compact
                        ? null
                        : ShortcutHint(
                            '${shortcutModifier(context)} L',
                            bordered: true,
                          ),
                    gap: compact ? 10 : 14,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 12 : 16,
                      vertical: 6,
                    ),
                    decoration: transparentInput,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
