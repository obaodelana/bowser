import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/tab.dart';
import '../../state/shell_state.dart';
import '../config/theme.dart';
import 'icons/book_icon.dart';

/// How long Ctrl must remain held before the switcher overlay appears, so
/// quick single-tap Ctrl+Tab ping-ponging switches without flashing.
const tabSwitcherShowDelay = Duration(milliseconds: 80);

const _cardWidth = 176.0;
const _cardHeight = 146.0;
const _cardGap = 12.0;
const _trayPadding = 18.0;

/// Floating MRU tab switcher shown while holding Ctrl+Tab.
///
/// Mirrors the "Tab Switcher Overlay" Icon + Genre + Reference design in
/// `Bowser.fig`: each open tab in the active space (plus `null` for New tab)
/// renders as a zero-latency card in MRU order. Clicking a card commits to it;
/// tapping the scrim cancels without switching.
class TabSwitcherOverlay extends ConsumerStatefulWidget {
  const TabSwitcherOverlay({super.key});

  @override
  ConsumerState<TabSwitcherOverlay> createState() => _TabSwitcherOverlayState();
}

class _TabSwitcherOverlayState extends ConsumerState<TabSwitcherOverlay> {
  final _scrollController = ScrollController();
  Timer? _showTimer;
  bool _visible = false;

  @override
  void dispose() {
    _showTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleCycleChange(TabCycleState? prev, TabCycleState? next) {
    if (next == null) {
      _showTimer?.cancel();
      _showTimer = null;
      if (_visible) setState(() => _visible = false);
      return;
    }
    if (prev == null) {
      _showTimer?.cancel();
      _showTimer = Timer(tabSwitcherShowDelay, () {
        if (!mounted || ref.read(tabCycleProvider) == null) return;
        setState(() => _visible = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToSelected(next.selectedIndex, jump: true);
        });
      });
    } else if (_visible && prev.selectedIndex != next.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToSelected(next.selectedIndex);
      });
    }
  }

  void _scrollToSelected(int index, {bool jump = false}) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    final itemStart = index * (_cardWidth + _cardGap);
    final itemEnd = itemStart + _cardWidth;
    final viewport = position.viewportDimension;
    double? target;
    if (itemStart < position.pixels) {
      target = itemStart;
    } else if (itemEnd > position.pixels + viewport) {
      target = itemEnd - viewport;
    }
    if (target == null) return;
    final clamped = target.clamp(0.0, position.maxScrollExtent);
    if (jump) {
      _scrollController.jumpTo(clamped);
    } else {
      unawaited(
        _scrollController.animateTo(
          clamped,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TabCycleState?>(tabCycleProvider, _handleCycleChange);
    final cycle = ref.watch(tabCycleProvider);
    if (cycle == null || !_visible) return const SizedBox.shrink();

    final tabs = ref.watch(
      studySessionProvider.select((library) => library.space.tabs),
    );
    final tabById = {for (final tab in tabs) tab.uuid: tab};
    final session = ref.read(studySessionProvider.notifier);
    final theme = ShadTheme.of(context);
    final p = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final scrimColor = dark ? const Color(0x59000000) : const Color(0x24292C2F);

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalMargin = constraints.maxWidth <= 700 ? 32.0 : 64.0;
        final maxTrayWidth = math.max(
          220.0,
          math.min(constraints.maxWidth - horizontalMargin, 920.0),
        );
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: session.cancelTabCycle,
                child: ColoredBox(color: scrimColor),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxTrayWidth),
                child: DecoratedBox(
                  key: const ValueKey('tab-switcher-overlay'),
                  decoration: BoxDecoration(
                    color: p.popover,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: dark
                          ? const Color(0x2EE3EBF1)
                          : const Color(0x26222B32),
                    ),
                    boxShadow: dark
                        ? const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 64,
                              offset: Offset(0, 24),
                            ),
                            BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 14,
                              offset: Offset(0, 4),
                            ),
                          ]
                        : const [
                            BoxShadow(
                              color: Color(0x261C273E),
                              blurRadius: 56,
                              offset: Offset(0, 20),
                            ),
                            BoxShadow(
                              color: Color(0x121C273E),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(_trayPadding),
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < cycle.entries.length; i++) ...[
                            if (i > 0) const SizedBox(width: _cardGap),
                            _TabSwitcherCard(
                              tab: cycle.entries[i] == null
                                  ? null
                                  : tabById[cycle.entries[i]],
                              selected: i == cycle.selectedIndex,
                              onTap: () =>
                                  session.commitTabCycleTo(cycle.entries[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TabSwitcherCard extends StatefulWidget {
  const _TabSwitcherCard({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final Tab? tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TabSwitcherCard> createState() => _TabSwitcherCardState();
}

class _TabSwitcherCardState extends State<_TabSwitcherCard> {
  bool _hovered = false;

  static String _genreLabel(StudyTab anchor) {
    final genre = bookGenreFor(anchor.location?.bookId, kind: anchor.kind);
    return switch (genre) {
      BookGenre.law => 'LAW',
      BookGenre.history => 'HISTORY',
      BookGenre.poetry => 'POETRY',
      BookGenre.prophets => 'PROPHETS',
      BookGenre.gospels => 'GOSPEL',
      BookGenre.epistles => 'EPISTLES',
      BookGenre.apocalyptic => 'APOCALYPTIC',
      BookGenre.deuterocanon => 'DEUTEROCANON',
      BookGenre.fallback => switch (anchor.kind) {
        StudyTabKind.commentary => 'COMMENTARY',
        StudyTabKind.notes => 'NOTES',
        StudyTabKind.bible => 'PASSAGE',
      },
    };
  }

  /// Strips the trailing ` RESOURCEID` suffix from a tab title when present
  /// because the translation badge is already shown in the card's top-right.
  static String _displayReference(StudyTab anchor) {
    final suffix = ' ${anchor.resourceId.toUpperCase()}';
    if (anchor.title.endsWith(suffix) && anchor.title.length > suffix.length) {
      return anchor.title.substring(0, anchor.title.length - suffix.length);
    }
    return anchor.title;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final p = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final anchor = widget.tab?.currentStudyTab;

    final Color bg = widget.selected
        ? p.background
        : _hovered
        ? p.accent
        : p.canvas;
    final Color borderColor = widget.selected
        ? p.foreground
        : _hovered
        ? (dark ? const Color(0x2EE3EBF1) : const Color(0x26222B32))
        : p.border;
    final double borderWidth = widget.selected ? 2 : 1;

    final Color genreColor = anchor == null
        ? p.mutedForeground
        : BookIcon.resolveColor(
            p,
            bookId: anchor.location?.bookId,
            kind: anchor.kind,
            selected: true,
          );
    final Color badgeBg = dark
        ? const Color(0x14E3EBF1)
        : const Color(0x0D222B32);
    final Color iconWellBg = dark
        ? const Color(0x0AE3EBF1)
        : const Color(0x08222B32);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Semantics(
          button: true,
          selected: widget.selected,
          label: anchor == null ? 'New tab' : anchor.title,
          child: Container(
            key: ValueKey('tab-switcher-card-${widget.tab?.uuid ?? 'new-tab'}'),
            width: _cardWidth,
            height: _cardHeight,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      anchor == null ? 'SEARCH' : _genreLabel(anchor),
                      style: TextStyle(
                        fontFamily: 'Chrome',
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.1,
                        color: genreColor,
                      ),
                    ),
                    if (anchor != null && anchor.resourceId.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          anchor.resourceId.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Chrome',
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.6,
                            color: p.mutedForeground,
                          ),
                        ),
                      ),
                  ],
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconWellBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: anchor == null
                      ? Icon(Icons.add, size: 24, color: p.mutedForeground)
                      : BookIcon(
                          bookId: anchor.location?.bookId,
                          kind: anchor.kind,
                          selected: true,
                          size: 28,
                        ),
                ),
                Text(
                  anchor == null ? 'New tab' : _displayReference(anchor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Reading',
                    fontSize: 16,
                    height: 1.25,
                    color: p.foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
