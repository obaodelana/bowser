import 'study_tab.dart';
import 'tab_page.dart';

/// Resolves a tab's stored reference — resource and location — into page
/// content.
///
/// Matching uses the reference only, never tab identity; an unresolvable
/// reference yields null. Implementations live in the data layer; tabs never
/// know where or how content is loaded.
abstract interface class PageStore {
  TabPage? pageFor(StudyTab tab);
}
