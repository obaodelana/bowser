import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Every global keyboard shortcut owned by the reading shell.
///
/// Focus-local interactions (search dropdown navigation, modal sheet Escape,
/// and Shift-click chapter selection) remain inside their own widgets so
/// private widget state stays encapsulated.
enum AppShortcut {
  cancelTabCycle(
    key: LogicalKeyboardKey.escape,
    labelKey: 'Esc',
    description: 'Cancel tab switcher',
  ),
  closeReferenceSelector(
    key: LogicalKeyboardKey.escape,
    labelKey: 'Esc',
    description: 'Close reference selector',
  ),
  newTab(
    key: LogicalKeyboardKey.keyT,
    usesPrimaryModifier: true,
    labelKey: 'T',
    description: 'Open new tab',
  ),
  focusSearch(
    key: LogicalKeyboardKey.keyL,
    usesPrimaryModifier: true,
    labelKey: 'L',
    description: 'Focus search bar',
  ),
  toggleSidebar(
    key: LogicalKeyboardKey.keyS,
    usesPrimaryModifier: true,
    labelKey: 'S',
    description: 'Toggle sidebar',
  ),
  toggleReferenceSelector(
    key: LogicalKeyboardKey.keyK,
    usesPrimaryModifier: true,
    labelKey: 'K',
    description: 'Toggle reference selector on Bible tabs and new-tab page',
  ),
  closeTab(
    key: LogicalKeyboardKey.keyW,
    usesPrimaryModifier: true,
    labelKey: 'W',
    description: 'Close active tab',
  ),
  nextTab(
    key: LogicalKeyboardKey.tab,
    usesControlOnly: true,
    labelKey: 'Tab',
    description: 'Switch to next tab',
  ),
  previousTab(
    key: LogicalKeyboardKey.tab,
    usesControlOnly: true,
    usesShift: true,
    labelKey: 'Tab',
    description: 'Switch to previous tab',
  ),
  previousChapter(
    key: LogicalKeyboardKey.arrowLeft,
    labelKey: '←',
    description: 'Previous chapter',
  ),
  nextChapter(
    key: LogicalKeyboardKey.arrowRight,
    labelKey: '→',
    description: 'Next chapter',
  ),
  previousVerse(
    key: LogicalKeyboardKey.arrowUp,
    labelKey: '↑',
    description: 'Previous verse',
  ),
  nextVerse(
    key: LogicalKeyboardKey.arrowDown,
    labelKey: '↓',
    description: 'Next verse',
  );

  const AppShortcut({
    required this.key,
    required this.labelKey,
    required this.description,
    this.usesPrimaryModifier = false,
    this.usesControlOnly = false,
    this.usesShift = false,
  });

  final LogicalKeyboardKey key;
  final String labelKey;
  final String description;

  /// True for Cmd (macOS/iOS) or Ctrl (other platforms) shortcuts.
  final bool usesPrimaryModifier;

  /// True for Ctrl-only chords (e.g. Ctrl+Tab, since Cmd+Tab belongs to macOS).
  final bool usesControlOnly;

  /// True when Shift must be held (e.g. Ctrl+Shift+Tab).
  final bool usesShift;

  /// Platform-appropriate display label for [ShortcutHint] badges and menus.
  String labelFor(TargetPlatform platform) {
    final primary = switch (platform) {
      TargetPlatform.macOS || TargetPlatform.iOS => '⌘',
      _ => 'Ctrl',
    };
    if (usesPrimaryModifier) return '$primary $labelKey';
    if (usesControlOnly) {
      return usesShift ? 'Ctrl Shift $labelKey' : 'Ctrl $labelKey';
    }
    return labelKey;
  }

  /// Convenience wrapper using the ambient [ThemeData.platform].
  String hintLabel(BuildContext context) =>
      labelFor(Theme.of(context).platform);
}

/// Snapshot of modifier keys for pure, deterministic shortcut matching.
final class ShortcutModifiers {
  const ShortcutModifiers({
    this.meta = false,
    this.control = false,
    this.alt = false,
    this.shift = false,
  });

  factory ShortcutModifiers.fromKeyboard(HardwareKeyboard keyboard) =>
      ShortcutModifiers(
        meta: keyboard.isMetaPressed,
        control: keyboard.isControlPressed,
        alt: keyboard.isAltPressed,
        shift: keyboard.isShiftPressed,
      );

  final bool meta;
  final bool control;
  final bool alt;
  final bool shift;

  bool get isPrimary => meta || control;
  bool get hasAny => meta || control || alt || shift;
}

/// Read-only shell state consulted by [AppShortcutManager] when deciding
/// whether a shortcut applies in the current UI context.
final class ShortcutContext {
  const ShortcutContext({
    required this.isRouteCurrent,
    required this.isMobilePanelOpen,
    required this.isTextInputFocused,
    required this.isNavMenuOpen,
    required this.isReferenceSelectorOpen,
    required this.hasActiveTab,
    required this.isBibleTab,
    required this.hasTabs,
    this.isTabCycleOpen = false,
  });

  final bool isRouteCurrent;
  final bool isMobilePanelOpen;
  final bool isTextInputFocused;
  final bool isNavMenuOpen;
  final bool isReferenceSelectorOpen;
  final bool hasActiveTab;
  final bool isBibleTab;
  final bool hasTabs;
  final bool isTabCycleOpen;

  /// True when the shell itself is active (either top-most, or obscured only
  /// by its own compact study-panel sheet — not a modal dialog).
  bool get allowsShellChords => isRouteCurrent || isMobilePanelOpen;
}

/// Centralized dispatcher for global app keyboard shortcuts.
///
/// Registered once with [HardwareKeyboard.instance] by `ReadingShell` so
/// shortcut precedence, modifier guards, and modal/focus checks live in one
/// place rather than being scattered across sibling widgets.
final class AppShortcutManager {
  AppShortcutManager({
    required this.readContext,
    required this.onAction,
    this.onTabCycleCommit,
    ShortcutModifiers Function()? readModifiers,
  }) : _readModifiers =
           readModifiers ??
           (() => ShortcutModifiers.fromKeyboard(HardwareKeyboard.instance));

  final ShortcutContext Function() readContext;

  /// Executes a resolved [AppShortcut]. Called only after all context and
  /// modifier guards pass.
  final void Function(AppShortcut shortcut) onAction;

  /// Called when the Control modifier is released so an in-progress
  /// Ctrl+Tab recency walk can commit its landed-on destination.
  final VoidCallback? onTabCycleCommit;
  final ShortcutModifiers Function() _readModifiers;

  bool _attached = false;

  /// Registers this manager as a [HardwareKeyboard] handler. Safe to call once
  /// in `initState`; pair with [detach] in `dispose`.
  void attach() {
    if (_attached) return;
    _attached = true;
    HardwareKeyboard.instance.addHandler(handleKeyEvent);
  }

  /// Unregisters this manager from [HardwareKeyboard].
  void detach() {
    if (!_attached) return;
    _attached = false;
    HardwareKeyboard.instance.removeHandler(handleKeyEvent);
  }

  /// Resolves [event] against the global shortcut table and current
  /// [ShortcutContext]. Returns null when the event should fall through.
  AppShortcut? resolve(KeyEvent event, {ShortcutModifiers? modifiers}) {
    if (event is! KeyDownEvent) return null;
    final mods = modifiers ?? _readModifiers();
    final ctx = readContext();
    final key = event.logicalKey;

    // 1. Escape cancels an active tab-switcher cycle (highest priority), or
    //    dismisses the open full-screen reference selector.
    if (key == LogicalKeyboardKey.escape && !mods.alt && !mods.meta) {
      if (ctx.isTabCycleOpen) return AppShortcut.cancelTabCycle;
      if (!mods.hasAny && ctx.isReferenceSelectorOpen) {
        return AppShortcut.closeReferenceSelector;
      }
    }

    // 2. While the tab switcher is active with Ctrl held, Left/Right arrows
    //    also step through the MRU cards.
    if (ctx.isTabCycleOpen &&
        mods.control &&
        !mods.meta &&
        !mods.alt &&
        ctx.allowsShellChords &&
        ctx.hasTabs) {
      if (key == LogicalKeyboardKey.arrowRight) return AppShortcut.nextTab;
      if (key == LogicalKeyboardKey.arrowLeft) return AppShortcut.previousTab;
    }

    // 3. Primary-modifier chords (Cmd/Ctrl, excluding Alt/Option combos).
    if (mods.isPrimary && !mods.alt && ctx.allowsShellChords) {
      if (key == LogicalKeyboardKey.keyT) return AppShortcut.newTab;
      if (key == LogicalKeyboardKey.keyL) return AppShortcut.focusSearch;
      if (key == LogicalKeyboardKey.keyS) return AppShortcut.toggleSidebar;
      if (key == LogicalKeyboardKey.keyK) {
        return (!ctx.hasActiveTab || ctx.isBibleTab)
            ? AppShortcut.toggleReferenceSelector
            : null;
      }
      if (key == LogicalKeyboardKey.keyW) {
        return ctx.hasActiveTab ? AppShortcut.closeTab : null;
      }
    }

    // 3. Ctrl+Tab / Ctrl+Shift+Tab walks open tabs (Cmd+Tab belongs to macOS).
    if (key == LogicalKeyboardKey.tab &&
        mods.control &&
        !mods.meta &&
        !mods.alt &&
        ctx.allowsShellChords &&
        ctx.hasTabs) {
      return mods.shift ? AppShortcut.previousTab : AppShortcut.nextTab;
    }

    // 4. Bare arrows walk chapters (left/right) and verses (up/down) on
    //    Bible reading pages when no menu, selector, dialog, or text input
    //    owns the focus.
    if (!mods.isPrimary &&
        !mods.alt &&
        !ctx.isNavMenuOpen &&
        !ctx.isReferenceSelectorOpen &&
        !ctx.isTextInputFocused &&
        ctx.isRouteCurrent &&
        ctx.isBibleTab) {
      return switch (key) {
        LogicalKeyboardKey.arrowLeft => AppShortcut.previousChapter,
        LogicalKeyboardKey.arrowRight => AppShortcut.nextChapter,
        LogicalKeyboardKey.arrowUp => AppShortcut.previousVerse,
        LogicalKeyboardKey.arrowDown => AppShortcut.nextVerse,
        _ => null,
      };
    }

    return null;
  }

  static bool _isControlKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.controlLeft ||
      key == LogicalKeyboardKey.controlRight ||
      key == LogicalKeyboardKey.control;

  /// [HardwareKeyboard] handler entry point.
  bool handleKeyEvent(KeyEvent event) {
    if (event is KeyUpEvent &&
        _isControlKey(event.logicalKey) &&
        !_readModifiers().control) {
      onTabCycleCommit?.call();
      return false;
    }
    final shortcut = resolve(event);
    if (shortcut == null) return false;
    onAction(shortcut);
    return true;
  }

  /// Whether any text input currently holds focus — used to keep arrow keys
  /// for the caret or suggestion list when typing.
  static bool hasFocusedTextInput() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    if (context.widget is EditableText ||
        context.findAncestorStateOfType<EditableTextState>() != null) {
      return true;
    }
    // ShadInput attaches its focus node above its EditableText, so the text
    // field may be a child/grandchild of the focused element.
    var found = false;
    context.visitChildElements((child) {
      if (found) return;
      child.visitChildElements((inner) {
        if (inner.widget is EditableText) found = true;
      });
      if (child.widget is EditableText) found = true;
    });
    return found;
  }
}
