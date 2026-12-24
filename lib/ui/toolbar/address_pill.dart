import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/bible_db.dart';
import '../../models/tab.dart';
import '../../state/shell_state.dart';
import 'bar_control_container.dart';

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
  const AddressPill({
    super.key,
    this.includeTranslation = true,
    this.popoverGroupId,
    this.onNavigate,
  });

  final bool includeTranslation;

  /// Shared [TapRegion] groupId when this pill is hosted inside an outer
  /// [ShadPopover] (e.g. the narrow reference chip), so tapping an option
  /// in a nested dropdown does not dismiss the outer popover before the
  /// chapter selector can open.
  final Object? popoverGroupId;

  /// Called after a chapter (or single-chapter book) navigation completes,
  /// allowing an outer popover/sheet to close itself.
  final VoidCallback? onNavigate;

  @override
  ConsumerState<AddressPill> createState() => _AddressPillState();
}

class _AddressPillState extends ConsumerState<AddressPill> {
  final _chapterPopover = ShadPopoverController();
  late final ShadSelectController<int> _chapterController;

  /// Book staged by the book dropdown, awaiting a chapter choice.
  String? _pendingBookId;

  @override
  void initState() {
    super.initState();
    final initialChapter = ref
        .read(studySessionProvider)
        .space
        .activeTab
        ?.currentStudyTab
        .location
        ?.chapter;
    _chapterController = ShadSelectController<int>(
      initialValue: initialChapter == null ? const {} : {initialChapter},
    );
    _chapterPopover.addListener(_onChapterPopoverToggle);
  }

  @override
  void dispose() {
    _chapterPopover.removeListener(_onChapterPopoverToggle);
    _chapterPopover.dispose();
    _chapterController.dispose();
    super.dispose();
  }

  /// Abandoning the chapter menu (tap outside / Escape — anything that
  /// closes it without a selection clearing [_pendingBookId] first)
  /// drops the staged book and restores the active chapter selection.
  void _onChapterPopoverToggle() {
    if (!_chapterPopover.isOpen && _pendingBookId != null && mounted) {
      final currentChapter = ref
          .read(studySessionProvider)
          .space
          .activeTab
          ?.currentStudyTab
          .location
          ?.chapter;
      _chapterController.value = currentChapter == null
          ? const {}
          : {currentChapter};
      setState(() => _pendingBookId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    // Keep the chapter controller aligned with external navigation (history,
    // chapter arrows, search, tab switches) when no book pick is staged.
    ref.listen<int?>(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab.location?.chapter,
      ),
      (_, nextChapter) {
        if (_pendingBookId != null) return;
        _chapterController.value = nextChapter == null
            ? const {}
            : {nextChapter};
      },
    );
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
            SizedBox(
              width: 76,
              child: _TranslationSegment(groupId: widget.popoverGroupId),
            ),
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
              groupId: widget.popoverGroupId,
              onChanged: (id) {
                if (id == bookId) {
                  setState(() => _pendingBookId = null);
                  return;
                }
                final chapters = shelf?.chapters(id) ?? const <int>[];
                if (chapters.length <= 1) {
                  setState(() => _pendingBookId = null);
                  session.goToReference(
                    bookId: id,
                    chapter: chapters.isNotEmpty ? chapters.first : 1,
                  );
                  widget.onNavigate?.call();
                  return;
                }
                // Stage the book and clear any pre-selected chapter so
                // picking chapter 1 (even from another book's chapter 1)
                // always registers as a fresh selection instead of a
                // deselection/reset (issue #28).
                _chapterController.value = const {};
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
              // Keep a stable key so _chapterPopover stays attached when
              // _pendingBookId stages a new book.
              key: const ValueKey('chapter-segment'),
              value: pending != null ? null : effectiveChapter,
              controller: _chapterController,
              label: '$effectiveChapter',
              options: [
                for (final c in effectiveChapters) (value: c, label: '$c'),
              ],
              enabled: shelf != null,
              popoverController: _chapterPopover,
              groupId: widget.popoverGroupId,
              onChanged: (c) {
                // Clear pending *before* the popover-close listener runs
                // so it does not fight the navigation.
                setState(() => _pendingBookId = null);
                _chapterController.value = {c};
                session.goToReference(bookId: effectiveBookId, chapter: c);
                widget.onNavigate?.call();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillShell(ShadColorScheme p, Widget child) {
    return BarControlContainer(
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
    required T? value,
    required String label,
    required List<({T value, String label})> options,
    required bool enabled,
    required double width,
    required ValueChanged<T> onChanged,
    ShadSelectController<T>? controller,
    ShadPopoverController? popoverController,
    Object? groupId,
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
          controller: controller,
          initialValue: controller == null ? value : null,
          placeholder: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.mutedForeground),
          ),
          // The options menu is exactly as wide as this segment box
          // (issue #12 review): without maxWidth it sizes to the
          // widest option and overflows the trigger.
          minWidth: width,
          maxWidth: width,
          popoverController: popoverController,
          groupId: groupId,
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
    return BarControlContainer(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(width: 76, child: _TranslationSegment()),
    );
  }
}

/// The translation segment of [AddressPill]. Mirrors the old
/// TranslationSelector behaviour (installed ids, page's own translation,
/// switch re-anchors the tab) with pill-appropriate padding.
class _TranslationSegment extends ConsumerWidget {
  const _TranslationSegment({this.groupId});

  final Object? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final installed = ref.watch(installedTranslationsProvider);
    final activeTabResource = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab.resourceId,
      ),
    );
    final active = activeTabResource ?? ref.watch(activeTranslationIdProvider);
    final current = installed.contains(active)
        ? active
        : (installed.isNotEmpty ? installed.first : active);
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
      groupId: groupId,
      initialValue: current,
      enabled: installed.isNotEmpty,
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
