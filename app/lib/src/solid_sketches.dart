import 'package:cad_solid/cad_solid.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'sketch_model.dart';
import 'sketch_page.dart';
import 'solid_editing.dart';
import 'solid_model.dart';

/// Over the 3D view while [editing] is open there, drawn in [frame] of the
/// solids, or else on a page.
Future<void> _open(
  BuildContext context,
  SolidModel m,
  Sketch sketch, {
  required SolidEditing? editing,
  required Frame3 frame,
  required bool Function(Sketch, Parameters) finish,
  required List<List<(double, double)>> Function() ground,
  bool starts = false,
}) async {
  final on = m.selected;
  final model = SketchModel(
    sketch,
    unitsPerMm: unitsPerMm(m.units),
    parameters: m.parameters,
  );
  if (starts) model.tool = SketchTool.rectangle;
  final hint = starts ? appL10n(context).solidSketchHint : null;
  String? use() {
    if (finish(model.sketch, model.parameters)) return null;
    final why = m.error;
    // It is shown with the sketch, so the solids let go of it.
    m.selected = on;
    return why;
  }

  if (editing?.startSketch(model, frame, onFinish: use, startHint: hint) ??
      false) {
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => SketchPage(
        model: model,
        ground: ground(),
        startHint: hint,
        onFinish: (_) => use(),
      ),
    ),
  );
}

/// Draws the outline of a new solid of [m].
Future<void> sketchSolid(
  BuildContext context,
  SolidModel m, [
  SolidEditing? editing,
]) => _open(
  context,
  m,
  Sketch.empty,
  editing: editing,
  frame: Frame3.world,
  ground: () => const [],
  finish: (s, names) => m.addSketch(s, parameters: names),
  starts: true,
);

/// Changes the sketch that the selected solid of [m] is made from.
Future<void> editSolidSketch(
  BuildContext context,
  SolidModel m, [
  SolidEditing? editing,
]) {
  final path = m.selected!;
  return _open(
    context,
    m,
    m.at(path).drawing,
    editing: editing,
    frame: m.frameAt(path),
    finish: (s, names) => m.applySketch(path, s, parameters: names),
    ground: () => m.groundUnder(path),
  );
}

/// Draws on face number [face] of the selected solid of [m] what is added to
/// it there, or with [cut] taken away.
Future<void> sketchOnSolid(
  BuildContext context,
  SolidModel m,
  int face, {
  required bool cut,
  SolidEditing? editing,
}) {
  final solid = m.selected!.single;
  final (:frame, :sketch) = m.shown[solid].sketchOn(face)!;
  return _open(
    context,
    m,
    sketch,
    editing: editing,
    frame: frame,
    finish: (s, names) =>
        m.addOnFace(solid, face, frame, s, cut: cut, parameters: names),
    ground: () => m.groundOf(m.shown[solid], face, frame),
    starts: true,
  );
}
