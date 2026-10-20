import 'package:bowser/ui/shell_controller.dart';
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
}
