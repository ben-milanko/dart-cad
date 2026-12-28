import 'package:cad_edit/cad_edit.dart' show CadOsnapMode;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../l10n/app_l10n.dart';

/// What else can be done to what a grip is on.
const _gripCommands = [
  ('MOVE', Icons.open_with),
  ('ROTATE', Icons.rotate_right),
  ('SCALE', Icons.aspect_ratio),
  ('MIRROR', Icons.flip),
];

/// What a right-click offers while a command runs: its options, a snap for
/// the next point and ways to move the view. [onDone] is called after any
/// item has done its work.
List<Widget> commandMenuItems(
  BuildContext context,
  CadViewController c, {
  required VoidCallback onZoomExtents,
  required VoidCallback onDone,
}) {
  final cmd = c.command;
  if (cmd == null) return const [];
  final l = appL10n(context);
  final s = cadL10n(context);
  final options = c.commandOptions;

  Widget item(String label, VoidCallback act, [IconData? icon]) =>
      CadMenuItem(label, () {
        act();
        onDone();
      }, icon: icon);

  return [
    item(l.enterKey, c.enter, Icons.keyboard_return),
    item(s.cancel, () {
      // The first cancel only comes back from panning.
      if (c.tool != CadTool.select) c.tool = CadTool.select;
      c.cancel();
    }, Icons.close),
    if (options.isNotEmpty) const CadMenuDivider(),
    for (final k in options) item(keywordLabel(k, s), () => c.commandInput(k)),
    if (cmd is GripCommand) ...[
      const CadMenuDivider(),
      for (final (name, icon) in _gripCommands)
        item(commandLabel(name, s), () => c.runCommand(name), icon),
    ],
    const CadMenuDivider(),
    if (c.takesPoint)
      CadSubmenu(
        icon: const Icon(Icons.adjust, size: 16),
        items: snapMenuItems(context, c, onDone: onDone),
        child: Text(l.snapNextPoint),
      ),
    item(l.toolPan, () => c.tool = CadTool.pan, Icons.pan_tool_outlined),
    item(l.zoomExtents, onZoomExtents, Icons.fit_screen),
  ];
}

/// The snaps that can be asked for the next point only.
List<Widget> snapMenuItems(
  BuildContext context,
  CadViewController c, {
  required VoidCallback onDone,
}) {
  final s = cadL10n(context);
  return [
    for (final m in [...CadOsnapMode.values, null])
      CadMenuItem(m == null ? s.osnapNone : osnapLabel(m, s), () {
        if (c.takesPoint) c.snapOnce(m);
        onDone();
      }),
  ];
}
