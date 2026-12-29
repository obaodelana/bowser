// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/user_prefs.dart';
import '../../state/shell_state.dart';
import '../widgets/quiet_icon_button.dart';

/// The theme control: one quiet button cycling light → dark → auto, every
/// stop persisted with the rest of the prefs. The icon shows the current
/// state; the tooltip names where the next tap lands.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = ref.watch(themeSettingProvider);
    return QuietIconButton(
      label: switch (setting) {
        ThemeSetting.light => 'Switch to dark theme',
        ThemeSetting.dark => 'Follow the system theme',
        ThemeSetting.auto => 'Switch to light theme',
      },
      onPressed: () => ref.read(themeSettingProvider.notifier).cycle(),
      icon: Icon(switch (setting) {
        ThemeSetting.light => Icons.light_mode_outlined,
        ThemeSetting.dark => Icons.dark_mode_outlined,
        ThemeSetting.auto => Icons.brightness_auto_outlined,
      }, size: 16),
    );
  }
}
