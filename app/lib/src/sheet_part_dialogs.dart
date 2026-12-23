import 'package:cad_solid/cad_solid.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'export_file.dart';
import 'lasercut.dart';
import 'sheet_metal_model.dart';
import 'sketch_model.dart';
import 'sketch_page.dart';
import 'workshop_drawing.dart';

/// The part being edited, for what is made from it.
extension SheetPartOutput on SheetMetalModel {
  LasercutPart get lasercutPart =>
      LasercutPart(flat, scale: 1 / unitsPerMm(units));

  WorkshopPart get workshopPart => WorkshopPart(
    part.mesh(tolerance: 0.01 * unitsPerMm(units)),
    units,
    flat: flat,
  );
}

/// Edits the sketch of the selected piece of [m] on a page of its own.
Future<void> editSheetSketch(BuildContext context, SheetMetalModel m) async {
  final path = m.selected;
  final step = m.step;
  final model = sheetSketchModel(m, m.sketch);
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => SketchPage(
        model: model,
        onFinish: (s) {
          m.selected = path;
          return m.applySketch(s, parameters: model.parameters)
              ? null
              : m.error;
        },
      ),
    ),
  );
  // A refusal was shown there.
  if (m.error != null) m.step = step;
}

/// [sketch] of [m], with the names that its sizes can use.
SketchModel sheetSketchModel(SheetMetalModel m, Sketch sketch) => SketchModel(
  sketch,
  unitsPerMm: unitsPerMm(m.units),
  parameters: m.parameters,
);

/// Edits the line that [m] is folded along, likewise.
Future<void> editSheetProfile(BuildContext context, SheetMetalModel m) {
  final model = sheetSketchModel(m, m.part.profile!.sketch);
  return Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => SketchPage(
        model: model,
        onFinish: (s) =>
            m.applyProfile(s, parameters: model.parameters) ? null : m.error,
      ),
    ),
  );
}

/// Asks what kind of file to make of [m], and makes it. The name it was
/// given, or null when cancelled.
Future<String?> askPartExport(
  BuildContext context,
  SheetMetalModel m, {
  required String name,
}) async {
  final l = appL10n(context);
  final export = await showDialog<Future<String?> Function()>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(l.sheetExport),
      children: [
        for (final (label, run) in [
          (
            l.lasercutMenu,
            () => makeLasercut(context, parts: [m.lasercutPart], drawing: name),
          ),
          (l.solidExportStep, () => exportPartStep(context, m, name: name)),
          (l.sheetExportStl, () => exportPartStl(context, m, name: name)),
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog, run),
            child: Text(label),
          ),
      ],
    ),
  );
  return context.mounted ? await export?.call() : null;
}

Future<String?> exportPartStl(
  BuildContext context,
  SheetMetalModel m, {
  required String name,
}) => exportFile(
  context,
  m.encodeStlFile(),
  name: '$name.stl',
  label: 'STL',
  mimeType: 'model/stl',
);

Future<String?> exportPartStep(
  BuildContext context,
  SheetMetalModel m, {
  required String name,
}) => exportFile(
  context,
  m.encodeStepFile(name),
  name: '$name.step',
  label: 'STEP',
  mimeType: 'model/step',
);
