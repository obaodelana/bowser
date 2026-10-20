import 'package:flutter/material.dart';

import '../data/fixtures.dart';

/// Preview-only state. Nothing is written to storage or fetched remotely.
class ShellController extends ChangeNotifier {
  final List<String?> _history = ['john'];
  int _historyIndex = 0;
  int _spaceIndex = 0;
  bool _dark = false;

  bool get dark => _dark;
  StudySpace get space => fixtureSpaces[_spaceIndex];
  int get spaceIndex => _spaceIndex;
  String? get selectedId => _history[_historyIndex];
  ReadingDocument? get document => documents[selectedId];
  bool get canGoBack => _historyIndex > 0;
  bool get canGoForward => _historyIndex < _history.length - 1;

  void select(String? id) {
    if (selectedId == id) return;
    _history.removeRange(_historyIndex + 1, _history.length);
    _history.add(id);
    _historyIndex++;
    notifyListeners();
  }

  void back() {
    if (!canGoBack) return;
    _historyIndex--;
    notifyListeners();
  }

  void forward() {
    if (!canGoForward) return;
    _historyIndex++;
    notifyListeners();
  }

  void selectSpace(int index) {
    _spaceIndex = index;
    _history.clear();
    _history.add(space.pinned.firstOrNull ?? space.open.firstOrNull);
    _historyIndex = 0;
    notifyListeners();
  }

  void toggleTheme() {
    _dark = !_dark;
    notifyListeners();
  }
}
