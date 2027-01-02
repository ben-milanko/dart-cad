import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'agent/person_only.dart';
import 'document_tab.dart';

List<String> dwgLosses(
  BuildContext context,
  CadDrawing d,
  DwgSave save,
  bool partDirty,
) {
  final l = appL10n(context), s = cadL10n(context);
  String? label(String key, bool simplified) => switch (key) {
    'RGB' => l.dwgNearestColor,
    'ACI' => l.propColor,
    'TRANSPARENCY' => l.dwgTransparency,
    'NAME' => simplified ? l.dwgRenamed : l.propName,
    'LAYER' => l.propLayer,
    'LAYER OVERRIDE' => l.dwgViewportLayers,
    'LTYPE' => l.propLinetype,
    'LINEWEIGHT' => l.propLineweight,
    'STYLE' => l.textStyle,
    'DIMSTYLE' => l.dimStyle,
    'ARROW' => l.dimArrowheads,
    'INSUNITS' => l.infoUnits,
    'FONT' => l.propFont,
    'SCAN' => l.scanFileType,
    'XREF' => l.linksTitle,
    'HISTORY' || 'DARTCAD' => l.history3d,
    'SURFACE' => l.dwgSolidFaces,
    '3DSOLID' => simplified ? l.dwgSolidEdges : l.solids,
    'BLOCK' => l.infoBlocks,
    'LAYOUT' || 'CTAB' || 'PAGE' => l.infoLayouts,
    'VIEW' => l.view3d,
    'LTSCALE' || 'MODEL SCALE' || 'PLOT SCALE' => l.propScale,
    'CLIP' => l.dwgClip,
    'ASSOCIATION' => l.dwgLinks,
    'HATCH' || 'SEED' => s.entityHatch,
    'ATTRIB' || 'ATTDEF' => s.entityAttributeDefinition,
    'LINE' => s.entityLine,
    'POINT' => s.entityPoint,
    'ARC' => s.entityArc,
    'CIRCLE' => s.entityCircle,
    'ELLIPSE' => s.entityEllipse,
    'POLYLINE' || 'LWPOLYLINE' => s.entityPolyline,
    'SOLID' => s.entitySolid,
    '3DFACE' => s.entity3dFace,
    'SPLINE' => s.entitySpline,
    'TEXT' => s.entityText,
    'MTEXT' => s.entityMText,
    'DIMENSION' => s.entityDimension,
    'INSERT' => s.entityBlockReference,
    'VIEWPORT' => s.entityViewport,
    'LEADER' => s.entityLeader,
    'IMAGE' => s.entityImage,
    'WIPEOUT' => s.entityWipeout,
    'MLINE' => s.entityMultiline,
    'RAY' => s.entityRay,
    'XLINE' => s.entityConstructionLine,
    'TOLERANCE' => s.entityTolerance,
    _ => null,
  };

  var other = 0;
  String list(
    Map<String, int> a,
    Map<String, int> b, {
    bool simplified = false,
  }) {
    final counts = <String, int>{};
    for (final e in [...a.entries, ...b.entries]) {
      final name = label(e.key, simplified);
      if (name == null && !simplified) {
        other += e.value;
        continue;
      }
      final key = name ?? e.key;
      counts[key] = (counts[key] ?? 0) + e.value;
    }
    return counts.entries.map((e) => '${e.key} ×${e.value}').join('\n');
  }

  final lost = list(d.omitted, save.unsaved);
  final simpler = list(d.simplified, save.simplified, simplified: true);
  return [
    if (lost.isNotEmpty) l.importPdfLeftOut(lost),
    if (simpler.isNotEmpty) l.overwriteSimplified(simpler),
    if (DocumentTab.damaged(d)) l.overwriteUnreadable,
    if (partDirty) l.dwgPartEdits,
    if (other != 0) l.importPdfLeftOut('${l.dwgOtherData} ×$other'),
  ];
}

Future<bool> confirmDwgCopy(BuildContext context, List<String> lines) {
  final l = appL10n(context);
  return _ask(context, l.dwgCopyTitle, lines.join('\n\n'), l.saveCopy);
}

Future<bool> chooseAnotherDwgName(BuildContext context, String name) {
  final l = appL10n(context);
  return _ask(context, l.dwgInUse, name, l.dwgChooseAnother);
}

Future<bool> _ask(
  BuildContext context,
  String title,
  String message,
  String action,
) => PersonOnly.ask(
  title,
  () async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => CadAlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(appL10n(context).cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false,
);
