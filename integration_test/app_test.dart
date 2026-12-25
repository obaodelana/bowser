import 'flows/reading_chrome_flow.dart';
import 'flows/reference_selector_flow.dart';
import 'flows/search_flow.dart';
import 'flows/startup_flow.dart';
import 'helpers/e2e_harness.dart';

/// End-to-end regression suite entrypoint.
///
/// Each domain's flows live under `integration_test/flows/` and share the
/// device-safe helpers in `integration_test/helpers/e2e_harness.dart`.
void main() {
  final testE2E = initE2EHarness();

  registerSearchFlows(testE2E);
  registerReferenceSelectorFlows(testE2E);
  registerReadingChromeFlows(testE2E);
  registerStartupFlows(testE2E);
}
