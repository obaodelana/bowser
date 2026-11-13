import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../models/study_space.dart';
import '../widgets/icons/study_space_icon.dart';

class StudySpaceSwitcher extends StatefulWidget {
  const StudySpaceSwitcher({
    super.key,
    required this.compact,
    required this.spaces,
    required this.selectedIndex,
    required this.onSelected,
  });
  final bool compact;
  final List<StudySpace> spaces;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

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

  @override
  Widget build(BuildContext context) {
    final p = ShadTheme.of(context).colorScheme;
    final compact = widget.compact;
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
                    'Separate places for your reading.\nPreview only · not saved on reload',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.6,
                      color: p.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < widget.spaces.length; i++)
              ShadButton.ghost(
                onPressed: () {
                  widget.onSelected(i);
                  _popover.hide();
                },
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: 218,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.spaces[i].name,
                              style: const TextStyle(fontSize: 11),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              widget.spaces[i].tabs.isEmpty
                                  ? 'No tabs yet'
                                  : '${widget.spaces[i].tabs.length} open',
                              style: TextStyle(
                                color: p.mutedForeground,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.selectedIndex == i)
                        const Icon(Icons.check, size: 15),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      child: Tooltip(
        message: 'Switch study space',
        waitDuration: const Duration(milliseconds: 500),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _popover.toggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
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
                        style: TextStyle(fontSize: 9, color: p.mutedForeground),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        widget.spaces[widget.selectedIndex].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: compact ? 10 : 11),
                      ),
                    ],
                  ),
                ),
                if (!compact)
                  Icon(Icons.unfold_more, size: 13, color: p.mutedForeground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
