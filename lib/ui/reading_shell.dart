import 'package:flutter/material.dart';

import '../data/fixtures.dart';
import 'new_tab_view.dart';
import 'reading_view.dart';
import 'shell_controller.dart';
import 'sidebar/study_sidebar.dart';
import 'toolbar/reading_toolbar.dart';
import 'widgets/preview_search.dart';

/// Composes the workspace. Child components receive values and callbacks, not
/// the controller, so they can be built and tested independently.
class ReadingShell extends StatelessWidget {
  const ReadingShell({super.key, required this.controller});
  final ShellController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth <= 700;
        return Row(
          children: [
            SizedBox(
              width: compact ? 137 : 205,
              child: StudySidebar(
                compact: compact,
                space: controller.space,
                spaces: fixtureSpaces,
                selectedId: controller.selectedId,
                selectedSpaceIndex: controller.spaceIndex,
                onSelect: controller.select,
                onSelectSpace: controller.selectSpace,
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  ReadingToolbar(
                    compact: compact,
                    document: controller.document,
                    dark: controller.dark,
                    onBack: controller.canGoBack ? controller.back : null,
                    onForward: controller.canGoForward
                        ? controller.forward
                        : null,
                    onToggleTheme: controller.toggleTheme,
                  ),
                  Expanded(
                    child: controller.document == null
                        ? NewTabView(
                            onSelect: controller.select,
                            compact: compact,
                          )
                        : ReadingView(
                            key: ValueKey(controller.selectedId),
                            document: controller.document!,
                            compact: compact,
                          ),
                  ),
                  if (controller.document != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 15 : 48,
                        16,
                        compact ? 15 : 48,
                        compact ? 20 : 28,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 650),
                          child: PreviewSearch(
                            compact: compact,
                            onPressed: () => controller.select(null),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
