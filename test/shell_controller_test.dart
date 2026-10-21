import 'package:bowser/ui/shell_controller.dart';
import 'package:bowser/domain/models/study_tab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('history branches, and a space switch resets it', () {
    final controller = ShellController();
    addTearDown(controller.dispose);
    expect(controller.selectedId, 'john');
    controller.select('psalm');
    controller.select(null);
    controller.back();
    expect(controller.selectedId, 'psalm');
    controller.select('genesis');
    expect(controller.canGoForward, isFalse);
    controller.selectSpace(1);
    expect(controller.selectedId, 'psalm');
    expect(controller.canGoBack, isFalse);
  });

  test('selection and history update the active tab in the space model', () {
    final controller = ShellController();
    addTearDown(controller.dispose);
    controller.select('commentary');
    expect(controller.space.activeTabId, 'commentary');
    expect(controller.selectedTab, isA<CommentaryTab>());
    expect(controller.document?.heading, 'The eternal Word');
    controller.back();
    expect(controller.space.activeTabId, 'john');
    controller.forward();
    expect(controller.space.activeTabId, 'commentary');
    controller.select(null);
    expect(controller.space.activeTab, isNull);
    expect(controller.document, isNull);
  });

  test('switching spaces preserves each active tab in memory only', () {
    final controller = ShellController();
    addTearDown(controller.dispose);
    controller.select('romans');
    controller.selectSpace(1);
    controller.selectSpace(0);
    expect(controller.selectedId, 'romans');
    expect(controller.space.activeTabId, 'romans');
    expect(controller.canGoBack, isFalse);

    final fresh = ShellController();
    addTearDown(fresh.dispose);
    expect(fresh.selectedId, 'john');
  });

  test('sample links resolve through tabs in the current space', () {
    final controller = ShellController();
    addTearDown(controller.dispose);
    controller.selectSpace(1);
    controller.select('genesis');
    expect(controller.space.tabs.map((tab) => tab.id), ['psalm', 'genesis']);
    expect(controller.space.activeTabId, 'genesis');
    expect(controller.document?.heading, 'The beginning');
    controller.select('missing');
    expect(controller.space.activeTabId, 'genesis');
  });
}
