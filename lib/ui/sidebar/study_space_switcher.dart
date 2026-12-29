// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/study_space.dart';
import '../widgets/icons/study_space_icon.dart';
import '../widgets/quiet_icon_button.dart';
import 'space_dialogs.dart';

/// The study-space switcher at the foot of the sidebar: the spaces that
/// exist, the one in view, and the way into making another.
///
/// A dumb widget: it lists what it is given and reports what the reader
/// chose — creating, renaming, deleting and switching are the host's
/// business.
class StudySpaceSwitcher extends StatefulWidget {
  const StudySpaceSwitcher({
    super.key,
    required this.compact,
    required this.spaces,
    required this.selectedSpaceId,
    required this.onSelected,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    this.triggerBuilder,
  });

  final bool compact;
  final List<StudySpace> spaces;

  /// The space in view.
  final String selectedSpaceId;

  /// Switches to the space with the given id.
  final ValueChanged<String> onSelected;

  /// Creates a space with the given name.
  final ValueChanged<String> onCreate;

  /// Renames the space with the given id.
  final void Function(String spaceId, String name) onRename;

  /// Deletes the space with the given id.
  final ValueChanged<String> onDelete;

  /// Optional custom trigger widget (used on the new-tab page's serif header
  /// dropdown); when null, renders the sidebar footer trigger.
  final Widget Function(
    BuildContext context,
    StudySpace? selected,
    VoidCallback toggle,
  )?
  triggerBuilder;

  @override
  State<StudySpaceSwitcher> createState() => _StudySpaceSwitcherState();
}

class _StudySpaceSwitcherState extends State<StudySpaceSwitcher> {
  final _popover = ShadPopoverController();

  @override
  void dispose() {
    _popover.dispose();
    super.dispose();
  }

  /// The space in view — the trigger names it.
  StudySpace? get _selected {
    final spaces = widget.spaces;
    if (spaces.isEmpty) return null;
    return spaces
            .where((space) => space.uuid == widget.selectedSpaceId)
            .firstOrNull ??
        spaces.first;
  }

  Future<void> _createSpace() async {
    _popover.hide();
    final name = await showSpaceNameDialog(
      context,
      title: 'New study space',
      description:
          'A separate place for your tabs, your recents and your reading.',
      confirmLabel: 'Create',
    );
    if (!mounted || name == null) return;
    widget.onCreate(name);
  }

  Future<void> _spaceActions(StudySpace space) async {
    _popover.hide();
    final dialogContext = context;
    final action = await showSpaceActionsDialog(dialogContext, space: space);
    if (!dialogContext.mounted || action == null) return;
    if (action == SpaceAction.rename) {
      final name = await showSpaceNameDialog(
        dialogContext,
        title: 'Rename study space',
        description: 'Give this space a name of its own.',
        confirmLabel: 'Save',
        initialName: space.name,
      );
      if (!dialogContext.mounted || name == null) return;
      widget.onRename(space.uuid, name);
      return;
    }
    final confirmed = await showDeleteSpaceDialog(dialogContext, space: space);
    if (!dialogContext.mounted || !confirmed) return;
    widget.onDelete(space.uuid);
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final compact = widget.compact;
    final short = MediaQuery.sizeOf(context).height < 480;
    final selected = _selected;
    return ShadPopover(
      controller: _popover,
      padding: EdgeInsets.zero,
      decoration: ShadDecoration(
        color: p.popover,
        border: ShadBorder.fromBorderSide(
          ShadBorderSide(color: p.border, width: 1),
          radius: BorderRadius.circular(12),
        ),
      ),
      popover: (context) => SizedBox(
        width: 250,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Study spaces',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Separate places for your reading.',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.6,
                      color: p.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            for (final space in widget.spaces) _spaceRow(context, space),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
              child: Container(height: 1, color: p.border),
            ),
            _newSpaceRow(),
          ],
        ),
      ),
      child: widget.triggerBuilder != null
          ? widget.triggerBuilder!(context, selected, _popover.toggle)
          : Tooltip(
              message: 'Switch study space',
              waitDuration: const Duration(milliseconds: 500),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _popover.toggle,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: short ? 8 : 16,
                  ),
                  child: Row(
                    children: [
                      StudySpaceIcon(
                        size: compact ? 16 : 18,
                        color: p.mutedForeground,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Study space',
                              style: TextStyle(
                                fontSize: 9,
                                color: p.mutedForeground,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              selected?.name ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: compact ? 10 : 11),
                            ),
                          ],
                        ),
                      ),
                      if (!compact)
                        Icon(
                          Icons.unfold_more,
                          size: 13,
                          color: p.mutedForeground,
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  /// One space: its name, how much is open in it, and the way into
  /// renaming or deleting it.
  Widget _spaceRow(BuildContext context, StudySpace space) {
    final p = ShadTheme.of(context).colorScheme;
    final isSelected = space.uuid == widget.selectedSpaceId;
    return ShadButton.ghost(
      onPressed: () {
        widget.onSelected(space.uuid);
        _popover.hide();
      },
      expands: true,
      height: 0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      foregroundColor: p.foreground,
      hoverBackgroundColor: p.accent,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  space.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
                const SizedBox(height: 5),
                Text(
                  space.tabs.isEmpty
                      ? 'No tabs yet'
                      : '${space.tabs.length} open',
                  style: TextStyle(color: p.mutedForeground, fontSize: 9),
                ),
              ],
            ),
          ),
          QuietIconButton(
            label: 'Space actions for ${space.name}',
            size: 26,
            padding: const EdgeInsets.all(6),
            icon: Icon(Icons.more_horiz, size: 14),
            onPressed: () => _spaceActions(space),
          ),
          if (isSelected) const Icon(Icons.check, size: 15),
        ],
      ),
    );
  }

  /// The way into a space of one's own.
  Widget _newSpaceRow() {
    final p = ShadTheme.of(context).colorScheme;
    return ShadButton.ghost(
      onPressed: _createSpace,
      expands: true,
      height: 0,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      foregroundColor: p.foreground,
      hoverBackgroundColor: p.accent,
      child: Row(
        children: [
          Icon(Icons.add, size: 15, color: p.mutedForeground),
          const SizedBox(width: 10),
          const Text('New study space', style: TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}
