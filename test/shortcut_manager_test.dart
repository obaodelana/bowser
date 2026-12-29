import 'package:bowser/ui/config/shortcut_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

KeyDownEvent _down(LogicalKeyboardKey key) => KeyDownEvent(
  physicalKey: PhysicalKeyboardKey.keyA,
  logicalKey: key,
  timeStamp: Duration.zero,
);

KeyUpEvent _up(LogicalKeyboardKey key) => KeyUpEvent(
  physicalKey: PhysicalKeyboardKey.keyA,
  logicalKey: key,
  timeStamp: Duration.zero,
);

ShortcutContext _context({
  bool isRouteCurrent = true,
  bool isMobilePanelOpen = false,
  bool isTextInputFocused = false,
  bool isNavMenuOpen = false,
  bool isReferenceSelectorOpen = false,
  bool hasActiveTab = true,
  bool isBibleTab = true,
  bool hasTabs = true,
  bool isTabCycleOpen = false,
}) => ShortcutContext(
  isRouteCurrent: isRouteCurrent,
  isMobilePanelOpen: isMobilePanelOpen,
  isTextInputFocused: isTextInputFocused,
  isNavMenuOpen: isNavMenuOpen,
  isReferenceSelectorOpen: isReferenceSelectorOpen,
  hasActiveTab: hasActiveTab,
  isBibleTab: isBibleTab,
  hasTabs: hasTabs,
  isTabCycleOpen: isTabCycleOpen,
);

void main() {
  group('AppShortcut.labelFor', () {
    test('formats primary modifier for Apple vs non-Apple platforms', () {
      expect(AppShortcut.newTab.labelFor(TargetPlatform.macOS), '⌘ T');
      expect(AppShortcut.newTab.labelFor(TargetPlatform.iOS), '⌘ T');
      expect(AppShortcut.newTab.labelFor(TargetPlatform.linux), 'Ctrl T');
      expect(AppShortcut.newTab.labelFor(TargetPlatform.windows), 'Ctrl T');
      expect(AppShortcut.newTab.labelFor(TargetPlatform.android), 'Ctrl T');

      expect(AppShortcut.focusSearch.labelFor(TargetPlatform.macOS), '⌘ L');
      expect(
        AppShortcut.toggleReferenceSelector.labelFor(TargetPlatform.macOS),
        '⌘ K',
      );
      expect(AppShortcut.nextTab.labelFor(TargetPlatform.macOS), 'Ctrl Tab');
      expect(
        AppShortcut.previousTab.labelFor(TargetPlatform.macOS),
        'Ctrl Shift Tab',
      );
      expect(AppShortcut.previousChapter.labelFor(TargetPlatform.macOS), '←');
    });
  });

  group('AppShortcutManager.resolve', () {
    test('ignores non-KeyDown events', () {
      final manager = AppShortcutManager(
        readContext: _context,
        onAction: (_) {},
      );
      expect(
        manager.resolve(
          _up(LogicalKeyboardKey.keyT),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );
    });

    test(
      'Escape closes reference selector only when open without modifiers',
      () {
        final openManager = AppShortcutManager(
          readContext: () => _context(isReferenceSelectorOpen: true),
          onAction: (_) {},
        );
        expect(
          openManager.resolve(
            _down(LogicalKeyboardKey.escape),
            modifiers: const ShortcutModifiers(),
          ),
          AppShortcut.closeReferenceSelector,
        );
        expect(
          openManager.resolve(
            _down(LogicalKeyboardKey.escape),
            modifiers: const ShortcutModifiers(meta: true),
          ),
          isNull,
        );

        final closedManager = AppShortcutManager(
          readContext: () => _context(isReferenceSelectorOpen: false),
          onAction: (_) {},
        );
        expect(
          closedManager.resolve(
            _down(LogicalKeyboardKey.escape),
            modifiers: const ShortcutModifiers(),
          ),
          isNull,
        );
      },
    );

    test('primary modifier chords resolve consistently and exclude Alt', () {
      final manager = AppShortcutManager(
        readContext: _context,
        onAction: (_) {},
      );

      for (final mods in const [
        ShortcutModifiers(meta: true),
        ShortcutModifiers(control: true),
      ]) {
        expect(
          manager.resolve(_down(LogicalKeyboardKey.keyT), modifiers: mods),
          AppShortcut.newTab,
        );
        expect(
          manager.resolve(_down(LogicalKeyboardKey.keyL), modifiers: mods),
          AppShortcut.focusSearch,
        );
        expect(
          manager.resolve(_down(LogicalKeyboardKey.keyS), modifiers: mods),
          AppShortcut.toggleSidebar,
        );
        expect(
          manager.resolve(_down(LogicalKeyboardKey.keyK), modifiers: mods),
          AppShortcut.toggleReferenceSelector,
        );
        expect(
          manager.resolve(_down(LogicalKeyboardKey.keyW), modifiers: mods),
          AppShortcut.closeTab,
        );
      }

      // Alt/Option combinations fall through for every chord.
      const altCtrl = ShortcutModifiers(control: true, alt: true);
      for (final key in const [
        LogicalKeyboardKey.keyT,
        LogicalKeyboardKey.keyL,
        LogicalKeyboardKey.keyS,
        LogicalKeyboardKey.keyK,
        LogicalKeyboardKey.keyW,
      ]) {
        expect(manager.resolve(_down(key), modifiers: altCtrl), isNull);
      }
    });

    test('Cmd/Ctrl+K works on new-tab page and Bible tabs only, and Cmd/Ctrl+W requires an active tab', () {
      final newTabManager = AppShortcutManager(
        readContext: () => _context(hasActiveTab: false, isBibleTab: false),
        onAction: (_) {},
      );
      expect(
        newTabManager.resolve(
          _down(LogicalKeyboardKey.keyK),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        AppShortcut.toggleReferenceSelector,
      );
      expect(
        newTabManager.resolve(
          _down(LogicalKeyboardKey.keyK),
          modifiers: const ShortcutModifiers(control: true),
        ),
        AppShortcut.toggleReferenceSelector,
      );
      expect(
        newTabManager.resolve(
          _down(LogicalKeyboardKey.keyW),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );

      final notesTabManager = AppShortcutManager(
        readContext: () => _context(hasActiveTab: true, isBibleTab: false),
        onAction: (_) {},
      );
      expect(
        notesTabManager.resolve(
          _down(LogicalKeyboardKey.keyK),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );
      expect(
        notesTabManager.resolve(
          _down(LogicalKeyboardKey.keyW),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        AppShortcut.closeTab,
      );
    });

    test('blocks shell chords when a modal dialog covers the shell, but allows them over mobile sheet', () {
      final dialogManager = AppShortcutManager(
        readContext: () =>
            _context(isRouteCurrent: false, isMobilePanelOpen: false),
        onAction: (_) {},
      );
      expect(
        dialogManager.resolve(
          _down(LogicalKeyboardKey.keyK),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );
      expect(
        dialogManager.resolve(
          _down(LogicalKeyboardKey.keyT),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );
      expect(
        dialogManager.resolve(
          _down(LogicalKeyboardKey.keyS),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );

      final sheetManager = AppShortcutManager(
        readContext: () =>
            _context(isRouteCurrent: false, isMobilePanelOpen: true),
        onAction: (_) {},
      );
      expect(
        sheetManager.resolve(
          _down(LogicalKeyboardKey.keyS),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        AppShortcut.toggleSidebar,
      );
      expect(
        sheetManager.resolve(
          _down(LogicalKeyboardKey.keyK),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        AppShortcut.toggleReferenceSelector,
      );
      // Reading arrows remain blocked while the sheet covers the reading page.
      expect(
        sheetManager.resolve(
          _down(LogicalKeyboardKey.arrowRight),
          modifiers: const ShortcutModifiers(),
        ),
        isNull,
      );
    });

    test('Ctrl+Tab and Ctrl+Shift+Tab cycle tabs only when tabs exist and Meta is not pressed', () {
      final manager = AppShortcutManager(
        readContext: _context,
        onAction: (_) {},
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.tab),
          modifiers: const ShortcutModifiers(control: true),
        ),
        AppShortcut.nextTab,
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.tab),
          modifiers: const ShortcutModifiers(control: true, shift: true),
        ),
        AppShortcut.previousTab,
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.tab),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );

      final emptyManager = AppShortcutManager(
        readContext: () => _context(hasTabs: false),
        onAction: (_) {},
      );
      expect(
        emptyManager.resolve(
          _down(LogicalKeyboardKey.tab),
          modifiers: const ShortcutModifiers(control: true),
        ),
        isNull,
      );
    });

    test('reading arrows fire only on unobstructed Bible reading pages', () {
      final manager = AppShortcutManager(
        readContext: _context,
        onAction: (_) {},
      );
      const none = ShortcutModifiers();
      expect(
        manager.resolve(_down(LogicalKeyboardKey.arrowLeft), modifiers: none),
        AppShortcut.previousChapter,
      );
      expect(
        manager.resolve(_down(LogicalKeyboardKey.arrowRight), modifiers: none),
        AppShortcut.nextChapter,
      );
      expect(
        manager.resolve(_down(LogicalKeyboardKey.arrowUp), modifiers: none),
        AppShortcut.previousVerse,
      );
      expect(
        manager.resolve(_down(LogicalKeyboardKey.arrowDown), modifiers: none),
        AppShortcut.nextVerse,
      );

      // Blocked by text input, open nav menu, open selector, non-Bible tab, or modifiers.
      for (final blockedCtx in [
        _context(isTextInputFocused: true),
        _context(isNavMenuOpen: true),
        _context(isReferenceSelectorOpen: true),
        _context(isBibleTab: false),
        _context(isRouteCurrent: false),
      ]) {
        final blocked = AppShortcutManager(
          readContext: () => blockedCtx,
          onAction: (_) {},
        );
        expect(
          blocked.resolve(
            _down(LogicalKeyboardKey.arrowRight),
            modifiers: none,
          ),
          isNull,
        );
      }

      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.arrowRight),
          modifiers: const ShortcutModifiers(meta: true),
        ),
        isNull,
      );
    });

    test('handleKeyEvent dispatches matching shortcut to onAction', () {
      final fired = <AppShortcut>[];
      final manager = AppShortcutManager(
        readContext: _context,
        onAction: fired.add,
        readModifiers: () => const ShortcutModifiers(meta: true),
      );

      expect(manager.handleKeyEvent(_down(LogicalKeyboardKey.keyK)), isTrue);
      expect(fired, equals([AppShortcut.toggleReferenceSelector]));
      expect(manager.handleKeyEvent(_down(LogicalKeyboardKey.keyZ)), isFalse);
      expect(fired, equals([AppShortcut.toggleReferenceSelector]));
    });

    test(
      'releasing Control commits tab cycle without swallowing the KeyUpEvent',
      () {
        var commits = 0;
        var ctrlPressed = false;
        final manager = AppShortcutManager(
          readContext: _context,
          onAction: (_) {},
          onTabCycleCommit: () => commits++,
          readModifiers: () => ShortcutModifiers(control: ctrlPressed),
        );

        // Releasing Ctrl when no other Ctrl key is held commits the cycle.
        expect(
          manager.handleKeyEvent(_up(LogicalKeyboardKey.controlLeft)),
          isFalse,
        );
        expect(commits, 1);

        expect(
          manager.handleKeyEvent(_up(LogicalKeyboardKey.controlRight)),
          isFalse,
        );
        expect(commits, 2);

        // If another Ctrl key is still held, do not commit yet.
        ctrlPressed = true;
        expect(
          manager.handleKeyEvent(_up(LogicalKeyboardKey.controlLeft)),
          isFalse,
        );
        expect(commits, 2);

        // Non-Control key-up never commits.
        ctrlPressed = false;
        expect(manager.handleKeyEvent(_up(LogicalKeyboardKey.tab)), isFalse);
        expect(commits, 2);
      },
    );

    test('Escape cancels an open tab cycle even with Ctrl held, and Ctrl+Arrows step cards', () {
      final manager = AppShortcutManager(
        readContext: () => _context(isTabCycleOpen: true),
        onAction: (_) {},
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.escape),
          modifiers: const ShortcutModifiers(control: true),
        ),
        AppShortcut.cancelTabCycle,
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.escape),
          modifiers: const ShortcutModifiers(),
        ),
        AppShortcut.cancelTabCycle,
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.arrowRight),
          modifiers: const ShortcutModifiers(control: true),
        ),
        AppShortcut.nextTab,
      );
      expect(
        manager.resolve(
          _down(LogicalKeyboardKey.arrowLeft),
          modifiers: const ShortcutModifiers(control: true),
        ),
        AppShortcut.previousTab,
      );
    });
  });
}
