import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';

import 'sheet_history_list.dart';
import 'sheet_metal_model.dart';
import 'sheet_toolbar.dart';

/// What a right-click on a part offers: what can go on [edge], or without
/// one in the selected piece, and what can be done to the selected step.
List<Widget> sheetContextItems(
  BuildContext context,
  SheetMetalModel m, {
  required SheetEdge? edge,
  required void Function(SheetTool tool) onTool,
}) => [
  for (final t
      in edge != null
          ? const [
              SheetTool.flange,
              SheetTool.hem,
              SheetTool.jog,
              SheetTool.bend,
            ]
          : [
              SheetTool.sketch,
              SheetTool.roundHole,
              SheetTool.rectangularHole,
              SheetTool.roundStamp,
              SheetTool.rectangularStamp,
              SheetTool.louvre,
              SheetTool.bead,
              if (m.bendToStiffen != null) SheetTool.stiffener,
            ])
    CadMenuItem(
      t.tool.labelIn(context),
      () => onTool(t),
      leading: t.tool.iconWidget(),
    ),
  const CadMenuDivider(),
  ...sheetStepItems(context, m, m.step, all: m.wholeGroup),
];
