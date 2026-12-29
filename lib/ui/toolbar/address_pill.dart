// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Tab;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../state/shell_state.dart';
import 'bar_control_container.dart';

/// Standalone translation dropdown control. Sits inline in the wide desktop
/// [BrowserBar], and inside the full-screen [ReferenceSelector] on narrow
/// desktop and mobile viewports.
class TranslationControl extends StatelessWidget {
  const TranslationControl({super.key});

  @override
  Widget build(BuildContext context) {
    return const BarControlContainer(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(width: 76, child: _TranslationSegment()),
    );
  }
}

class _TranslationSegment extends ConsumerWidget {
  const _TranslationSegment();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ShadTheme.of(context).colorScheme;
    final installed = ref.watch(installedTranslationsProvider);
    final activeTabResource = ref.watch(
      studySessionProvider.select(
        (library) => library.space.activeTab?.currentStudyTab.resourceId,
      ),
    );
    final active = activeTabResource ?? ref.watch(activeTranslationIdProvider);
    final current = installed.contains(active)
        ? active
        : (installed.isNotEmpty ? installed.first : active);
    const transparent = ShadDecoration(
      border: ShadBorder.none,
      focusedBorder: ShadBorder.none,
      secondaryBorder: ShadBorder.none,
      secondaryFocusedBorder: ShadBorder.none,
    );
    return ShadSelect<String>(
      key: ValueKey('translation-$current'),
      minWidth: 76,
      maxWidth: 76,
      initialValue: current,
      enabled: installed.isNotEmpty,
      onChanged: (id) {
        if (id != null && id != current) {
          ref.read(referenceSelectorOpenProvider.notifier).close();
          ref.read(studySessionProvider.notifier).switchTranslation(id);
        }
      },
      decoration: transparent,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      selectedOptionBuilder: (context, value) => Text(
        value.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, color: p.mutedForeground),
      ),
      trailing: Icon(
        Icons.keyboard_arrow_down,
        size: 13,
        color: p.mutedForeground,
      ),
      options: [
        for (final id in installed)
          ShadOption<String>(
            value: id,
            selectedIcon: Icon(Icons.check, size: 14, color: p.mutedForeground),
            child: Text(
              id.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.foreground),
            ),
          ),
      ],
    );
  }
}
