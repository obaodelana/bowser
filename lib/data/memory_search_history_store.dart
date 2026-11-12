import '../models/search_history.dart';

/// The in-memory [SearchHistoryStore] for previews and tests: nothing survives
/// a reload.
final class MemorySearchHistoryStore implements SearchHistoryStore {
  SearchHistory _history = SearchHistory();

  @override
  Future<SearchHistory> load() async => _history;

  @override
  Future<void> save(SearchHistory history) async {
    _history = history;
  }

  @override
  Future<void> close() async {}
}
