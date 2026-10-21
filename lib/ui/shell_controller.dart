import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import '../domain/models/study_space.dart';
import '../domain/models/study_tab.dart';

/// Preview-only state. Nothing is written to storage or fetched remotely.
class ShellController extends ChangeNotifier {
  ShellController() {
    _history.add(space.activeTabId);
  }

  final List<StudySpace> _spaces = List.of(fixtureSpaces);
  final List<String?> _history = [];
  int _historyIndex = 0;
  int _spaceIndex = 0;
  bool _dark = false;

  bool get dark => _dark;
  List<StudySpace> get spaces => List.unmodifiable(_spaces);
  StudySpace get space => _spaces[_spaceIndex];
  int get spaceIndex => _spaceIndex;
  String? get selectedId => _history[_historyIndex];
  StudyTab? get selectedTab => space.activeTab;
  ReadingDocument? get document => fixtureDocumentFor(selectedTab);
  bool get canGoBack => _historyIndex > 0;
  bool get canGoForward => _historyIndex < _history.length - 1;

  void select(String? id) {
    if (selectedId == id) return;
    if (id != null && !space.tabs.any((tab) => tab.id == id)) {
      // Sample links can open a fixture that is not yet in this space.
      final tab = fixtureTabs.where((tab) => tab.id == id).firstOrNull;
      if (tab == null) return;
      _spaces[_spaceIndex] = StudySpace(
        id: space.id,
        name: space.name,
        tabs: [...space.tabs, tab],
        activeTabId: space.activeTabId,
      );
    }
    _history.removeRange(_historyIndex + 1, _history.length);
    _history.add(id);
    _historyIndex++;
    _syncActiveTab();
    notifyListeners();
  }

  void back() {
    if (!canGoBack) return;
    _historyIndex--;
    _syncActiveTab();
    notifyListeners();
  }

  void forward() {
    if (!canGoForward) return;
    _historyIndex++;
    _syncActiveTab();
    notifyListeners();
  }

  void selectSpace(int index) {
    _spaceIndex = index;
    _history.clear();
    _history.add(space.activeTabId);
    _historyIndex = 0;
    notifyListeners();
  }

  void _syncActiveTab() {
    _spaces[_spaceIndex] = StudySpace(
      id: space.id,
      name: space.name,
      tabs: space.tabs,
      activeTabId: selectedId,
    );
  }

  void toggleTheme() {
    _dark = !_dark;
    notifyListeners();
  }
}
