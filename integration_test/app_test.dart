import 'flows/reading_chrome_flow.dart';
import 'flows/reference_selector_flow.dart';
import 'flows/search_flow.dart';
import 'flows/sidebar_reorder_flow.dart';
import 'flows/startup_flow.dart';
import 'flows/tab_cycling_flow.dart';
import 'helpers/e2e_harness.dart';

/// End-to-end regression suite entrypoint.
///
/// Each domain's flows live under `integration_test/flows/` and share the
/// device-safe helpers in `integration_test/helpers/e2e_harness.dart`.
/// Pass `--dart-define=E2E_FLOW=<name>` (`search`, `reference_selector`,
/// `reading_chrome`, `sidebar_reorder`, `startup`, `tab_cycling`) to run a
/// single flow module.
const _selectedFlow = String.fromEnvironment('E2E_FLOW');

void main() {
  final testE2E = initE2EHarness();

  bool enabled(String name) => _selectedFlow.isEmpty || _selectedFlow == name;

  if (enabled('search')) registerSearchFlows(testE2E);
  if (enabled('reference_selector')) registerReferenceSelectorFlows(testE2E);
  if (enabled('reading_chrome')) registerReadingChromeFlows(testE2E);
  if (enabled('sidebar_reorder')) registerSidebarReorderFlows(testE2E);
  if (enabled('startup')) registerStartupFlows(testE2E);
  if (enabled('tab_cycling')) registerTabCyclingFlows(testE2E);
}
