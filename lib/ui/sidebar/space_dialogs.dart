import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/study_space.dart';

/// The name prompt behind creating and renaming a study space: one field,
/// one confirmation. The details a space will carry later — notes, colour —
/// have their place here too.
Future<String?> showSpaceNameDialog(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmLabel,
  String initialName = '',
}) => showShadDialog<String>(
  context: context,
  builder: (context) => _SpaceNameDialog(
    title: title,
    description: description,
    confirmLabel: confirmLabel,
    initialName: initialName,
  ),
);

class _SpaceNameDialog extends StatefulWidget {
  const _SpaceNameDialog({
    required this.title,
    required this.description,
    required this.confirmLabel,
    this.initialName = '',
  });

  final String title;
  final String description;
  final String confirmLabel;
  final String initialName;

  @override
  State<_SpaceNameDialog> createState() => _SpaceNameDialogState();
}

class _SpaceNameDialogState extends State<_SpaceNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _controller.dispose();
    super.dispose();
  }

  void _onText() => setState(() {});

  /// The name as it would be saved: trimmed, never blank, never too long.
  String get _name => _controller.text.trim();

  bool get _canSubmit =>
      _name.isNotEmpty && _name.length <= studySpaceNameLimit;

  void _submit() {
    if (!_canSubmit) return;
    Navigator.of(context).pop(_name);
  }

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    return ShadDialog(
      title: Text(
        widget.title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      description: Text(
        widget.description,
        style: TextStyle(fontSize: 11, height: 1.6, color: p.mutedForeground),
      ),
      actions: [
        ShadButton.ghost(
          onPressed: () => Navigator.of(context).pop(),
          foregroundColor: p.mutedForeground,
          hoverForegroundColor: p.mutedForeground,
          child: const Text('Cancel', style: TextStyle(fontSize: 11)),
        ),
        ShadButton(
          onPressed: _canSubmit ? _submit : null,
          child: Text(
            widget.confirmLabel,
            style: const TextStyle(fontSize: 11),
          ),
        ),
      ],
      child: ShadInput(
        controller: _controller,
        autofocus: true,
        maxLength: studySpaceNameLimit,
        placeholder: Text(
          'e.g. Sermon on the Mount',
          style: TextStyle(fontSize: 12, color: p.mutedForeground),
        ),
        style: const TextStyle(fontSize: 12),
        cursorColor: p.mutedForeground,
        onSubmitted: (_) => _submit(),
      ),
    );
  }
}

/// What the reader chose in a space's actions.
enum SpaceAction { rename, delete }

/// The space's own menu: rename it, or delete it with everything it holds.
Future<SpaceAction?> showSpaceActionsDialog(
  BuildContext context, {
  required StudySpace space,
}) => showShadDialog<SpaceAction>(
  context: context,
  builder: (context) {
    final p = ShadTheme.of(context).colorScheme;
    return ShadDialog(
      title: Text(
        space.name,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      description: Text(
        'A study space keeps its own tabs, recents and reading history.',
        style: TextStyle(fontSize: 11, height: 1.6, color: p.mutedForeground),
      ),
      actions: [
        ShadButton.ghost(
          onPressed: () => Navigator.of(context).pop(),
          foregroundColor: p.mutedForeground,
          hoverForegroundColor: p.mutedForeground,
          child: const Text('Cancel', style: TextStyle(fontSize: 11)),
        ),
        ShadButton.outline(
          onPressed: () => Navigator.of(context).pop(SpaceAction.rename),
          child: const Text('Rename', style: TextStyle(fontSize: 11)),
        ),
        ShadButton.destructive(
          onPressed: () => Navigator.of(context).pop(SpaceAction.delete),
          child: const Text('Delete', style: TextStyle(fontSize: 11)),
        ),
      ],
    );
  },
);

/// The confirmation behind deleting a study space.
Future<bool> showDeleteSpaceDialog(
  BuildContext context, {
  required StudySpace space,
}) async {
  final tabs = space.tabs.length;
  final confirmed = await showShadDialog<bool>(
    context: context,
    builder: (context) {
      final p = ShadTheme.of(context).colorScheme;
      return ShadDialog(
        title: const Text(
          'Delete study space?',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        description: Text(
          tabs == 0
              ? '“${space.name}” will be removed. This cannot be undone.'
              : '“${space.name}” and its $tabs open '
                    '${tabs == 1 ? 'tab' : 'tabs'} will be removed. '
                    'This cannot be undone.',
          style: TextStyle(fontSize: 11, height: 1.6, color: p.mutedForeground),
        ),
        actions: [
          ShadButton.ghost(
            onPressed: () => Navigator.of(context).pop(false),
            foregroundColor: p.mutedForeground,
            hoverForegroundColor: p.mutedForeground,
            child: const Text('Cancel', style: TextStyle(fontSize: 11)),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(fontSize: 11)),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
