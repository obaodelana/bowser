import 'tab.dart';
import 'tab_page.dart';

/// Resolves a study tab — resource and location reference — into rendered
/// page content.
///
/// The interface takes a `StudyTab` and produces a `TabPage`; matching and
/// loading are entirely up to the implementor. Unresolvable references yield
/// null. Implementations live in the data layer; tabs never know where or
/// how content is loaded.
abstract interface class PageStore {
  TabPage? pageFor(StudyTab tab);
}
