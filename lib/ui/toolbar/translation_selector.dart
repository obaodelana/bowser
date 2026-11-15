import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';

/// The compact translation selector riding the reference address. Live: it
/// lists the installed translations, shows the active tab's translation
/// (the page's own — what the address bar names), and switching re-anchors
/// the tab through `StudySession.switchTranslation`, which also makes the
/// choice the target for new searches.
class TranslationSelector extends ConsumerWidget {
  const TranslationSelector({
    super.key,
    required this.short,
    required this.compact,
  });
  final bool short;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final installed = ref.watch(installedTranslationsProvider);
    final titles = [for (final id in installed) id.toUpperCase()];
    // The address names the page's own translation: the active tab's
    // resource, or the target translation when no tab is open. Selected
    // from the session, not the identity-stable tab object — switching
    // mutates the tab in place.
    final activeTabResource = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab.resourceId,
      ),
    );
    final String current =
        activeTabResource ?? ref.watch(activeTranslationIdProvider);
    final transparent = const ShadDecoration(
      border: ShadBorder.none,
      focusedBorder: ShadBorder.none,
      secondaryBorder: ShadBorder.none,
      secondaryFocusedBorder: ShadBorder.none,
    );
    return ShadSelect<String>(
      initialValue: current,
      enabled: installed.length > 1,
      onChanged: (id) {
        if (id != null) {
          ref.read(studySessionProvider.notifier).switchTranslation(id);
        }
      },
      // The trigger is bare text in the address bar — no input box.
      decoration: transparent,
      padding: const EdgeInsets.symmetric(vertical: 16),
      selectedOptionBuilder: (context, value) => Text(
        value.toUpperCase(),
        style: TextStyle(fontSize: compact ? 9 : 11, color: p.mutedForeground),
      ),
      trailing: Icon(
        Icons.keyboard_arrow_down,
        size: 13,
        color: p.mutedForeground,
      ),
      options: [
        for (final (index, id) in installed.indexed)
          ShadOption(
            value: id,
            selectedIcon: Icon(Icons.check, size: 14, color: p.mutedForeground),
            child: Text(
              titles.isEmpty ? id.toUpperCase() : titles[index],
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }
}
