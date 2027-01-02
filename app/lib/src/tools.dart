import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import 'cad_icons.dart';
import 'shortcuts.dart';

/// A tool as menus, the ribbon and the command sheet show it.
///
/// [command] is what runs it: a name [CadViewController.runCommand] knows,
/// from the viewer or from [CadViewController.hostCommands]. Names starting
/// with an underscore are buttons of the window rather than commands: see
/// [ToolAction].
class AppTool {
  const AppTool(
    this.command,
    this.glyph, {
    this.alias = '',
    this.label,
    this.shortcut,
    this.typed,
  });

  final String command, alias;

  /// What the command line calls a button of the window.
  final String? typed;
  final CadGlyph glyph;

  /// The key that does the same with Cmd or Ctrl. Only shown: the page listens
  /// for it.
  final LogicalKeyboardKey? shortcut;

  /// Null for the command's own name in the viewer's strings.
  final String Function(AppLocalizations l)? label;

  /// The name in the UI language, with its key in brackets where the string
  /// has one: `Zoom extents (Home)`.
  String _fullLabel(BuildContext context) =>
      label?.call(appL10n(context)) ?? commandLabel(command, cadL10n(context));

  String labelIn(BuildContext context) =>
      _fullLabel(context)
          .replaceFirst(RegExp(r'\s*[(（][^()（）]*[)）]$'), '')
          .replaceFirst(RegExp(r'\s*(…|\.\.\.)$'), '');

  /// The name with the key or the short command that does the same.
  String tooltipIn(BuildContext context) {
    final full = _fullLabel(context);
    if (shortcut case final key?) return tipWithShortcut(labelIn(context), key);
    return alias.isEmpty || full != labelIn(context) ? full : '$full ($alias)';
  }

  /// What it does, in a line, or null when nothing tells more than the name.
  String? helpIn(BuildContext context) {
    if (label != null && !commandHelp.any((h) => h.$1 == command)) return null;
    final help = commandDescription(command, cadL10n(context));
    return help == command || help == _fullLabel(context) ? null : help;
  }

  Widget iconWidget([double size = CadIcon.small]) =>
      CadIcon(glyph, size: size);
}

/// What a button of the window does, and how it stands.
class ToolAction {
  const ToolAction(this.run, {this.on = false, this.enabled = true});

  final VoidCallback run;
  final bool on, enabled;
}

/// Every tool, by command. A new one goes here, and in `ribbon_layout.dart`
/// for where the ribbon shows it.
final Map<String, AppTool> tools = {for (final t in _all) t.command: t};

final _all = <AppTool>[
  // Draw.
  const AppTool('LINE', CadGlyph.line, alias: 'L'),
  const AppTool('PLINE', CadGlyph.polyline, alias: 'PL'),
  const AppTool('CIRCLE', CadGlyph.circle, alias: 'C'),
  const AppTool('ARC', CadGlyph.arc, alias: 'A'),
  const AppTool('RECTANG', CadGlyph.rectangle, alias: 'REC'),
  const AppTool('ELLIPSE', CadGlyph.ellipse, alias: 'EL'),
  const AppTool('POLYGON', CadGlyph.polygon, alias: 'POL'),
  const AppTool('POINT', CadGlyph.point, alias: 'PO'),
  const AppTool('SPLINE', CadGlyph.spline, alias: 'SPL'),
  const AppTool('XLINE', CadGlyph.constructionLine, alias: 'XL'),
  const AppTool('RAY', CadGlyph.ray),
  const AppTool('DONUT', CadGlyph.donut, alias: 'DO'),
  const AppTool('REVCLOUD', CadGlyph.cloud, alias: 'REVC'),
  const AppTool('HATCH', CadGlyph.hatch, alias: 'H'),
  const AppTool('DIVIDE', CadGlyph.divide, alias: 'DIV'),
  const AppTool('MEASURE', CadGlyph.measurePoints, alias: 'ME'),

  // Modify.
  const AppTool('MOVE', CadGlyph.move, alias: 'M'),
  const AppTool('COPY', CadGlyph.copy, alias: 'CO'),
  const AppTool('ROTATE', CadGlyph.rotate, alias: 'RO'),
  const AppTool('SCALE', CadGlyph.scale, alias: 'SC'),
  const AppTool('MIRROR', CadGlyph.mirror, alias: 'MI'),
  const AppTool('OFFSET', CadGlyph.offset, alias: 'O'),
  const AppTool('STRETCH', CadGlyph.stretch, alias: 'S'),
  const AppTool('TRIM', CadGlyph.trim, alias: 'TR'),
  const AppTool('EXTEND', CadGlyph.extend, alias: 'EX'),
  const AppTool('FILLET', CadGlyph.fillet, alias: 'F'),
  const AppTool('CHAMFER', CadGlyph.chamfer, alias: 'CHA'),
  const AppTool('BREAK', CadGlyph.breakLine, alias: 'BR'),
  const AppTool('ARRAY', CadGlyph.array, alias: 'AR'),
  AppTool(
    'ARRAYPOLAR',
    CadGlyph.polarArray,
    alias: 'AP',
    label: (l) => l.toolPolarArray,
  ),
  const AppTool('JOIN', CadGlyph.join, alias: 'J'),
  const AppTool('EXPLODE', CadGlyph.explode, alias: 'X'),
  const AppTool('MATCHPROP', CadGlyph.matchProperties, alias: 'MA'),
  const AppTool('ERASE', CadGlyph.erase, alias: 'E'),
  const AppTool('LENGTHEN', CadGlyph.lengthen, alias: 'LEN'),
  const AppTool('ALIGN', CadGlyph.align, alias: 'AL'),
  const AppTool('PEDIT', CadGlyph.editPolyline, alias: 'PE'),
  const AppTool('OVERKILL', CadGlyph.removeDuplicates, alias: 'OV'),
  const AppTool('PURGE', CadGlyph.purge, alias: 'PU'),

  // Annotate.
  const AppTool('TEXT', CadGlyph.text, alias: 'T'),
  const AppTool('MTEXT', CadGlyph.mtext, alias: 'MT'),
  const AppTool('LEADER', CadGlyph.leader, alias: 'LE'),
  AppTool(
    'DIMLINEAR',
    CadGlyph.dimension,
    alias: 'DLI',
    label: (l) => l.toolDimLinear,
  ),
  AppTool(
    'DIMALIGNED',
    CadGlyph.dimAligned,
    alias: 'DAL',
    label: (l) => l.toolDimAligned,
  ),
  AppTool(
    'DIMRADIUS',
    CadGlyph.dimRadius,
    alias: 'DRA',
    label: (l) => l.propRadius,
  ),
  AppTool(
    'DIMDIAMETER',
    CadGlyph.dimDiameter,
    alias: 'DDI',
    label: (l) => l.propDiameter,
  ),
  AppTool(
    'DIMANGULAR',
    CadGlyph.dimAngular,
    alias: 'DAN',
    label: (l) => l.propAngle,
  ),
  AppTool(
    'DIMORDINATE',
    CadGlyph.dimOrdinate,
    alias: 'DOR',
    label: (l) => l.toolDimOrdinate,
  ),
  AppTool(
    'DIMCONTINUE',
    CadGlyph.dimContinue,
    alias: 'DCO',
    label: (l) => l.toolDimContinue,
  ),
  AppTool(
    'DIMBASELINE',
    CadGlyph.dimBaseline,
    alias: 'DBA',
    label: (l) => l.toolDimBaseline,
  ),
  AppTool('STYLE', CadGlyph.textStyle, alias: 'ST', label: (l) => l.textStyles),
  AppTool('DIMSTYLE', CadGlyph.dimStyle, alias: 'D', label: (l) => l.dimStyles),

  // Blocks, and what is brought in.
  const AppTool('BLOCK', CadGlyph.block, alias: 'B'),
  const AppTool('INSERT', CadGlyph.insert, alias: 'I'),
  AppTool('BLOCKS', CadGlyph.blockPanel, label: (l) => l.infoBlocks),
  AppTool('DEVTOOLS', CadGlyph.devTools, label: (l) => l.devTools),
  const AppTool('XATTACH', CadGlyph.linkFile, alias: 'XA'),
  AppTool('XREF', CadGlyph.linkPanel, alias: 'XR', label: (l) => l.linksTitle),
  const AppTool('BEDIT', CadGlyph.editBlock, alias: 'BE'),
  AppTool(
    'BCLOSE',
    CadGlyph.closeBlock,
    alias: 'BC',
    label: (l) => l.closeBlock,
  ),
  const AppTool('ATTDEF', CadGlyph.attribute, alias: 'ATT'),
  AppTool(
    'ATTEDIT',
    CadGlyph.editAttributes,
    alias: 'ATE',
    label: (l) => l.editAttributes,
  ),
  const AppTool('ATTSYNC', CadGlyph.updateAttributes),
  AppTool('PDFIMPORT', CadGlyph.importPdf, label: (l) => l.importPdf),
  AppTool(
    'PHOTOTRACE',
    CadGlyph.tracePhoto,
    alias: 'PT',
    label: (l) => l.photoTitle,
  ),
  AppTool(
    'PAPERTRACE',
    CadGlyph.tracePaper,
    alias: 'PTD',
    label: (l) => l.paperTitle,
  ),
  AppTool('STEPIMPORT', CadGlyph.importStep, label: (l) => l.stepAdd),
  AppTool('SCANATTACH', CadGlyph.scan, label: (l) => l.scanAdd),
  const AppTool('SCANALIGN', CadGlyph.scanAlign),
  const AppTool('SCANSLICE', CadGlyph.scanSlice),
  const AppTool('SCANFIT', CadGlyph.scanFit),
  const AppTool('SCANCOMPARE', CadGlyph.scanCompare),
  AppTool('_fonts', CadGlyph.fonts, label: (l) => l.addShxFonts),

  // Layers and selection.
  AppTool('LAYISO', CadGlyph.layerIsolate, label: (l) => l.toolLayerIsolate),
  AppTool('LAYUNISO', CadGlyph.layerRestore, label: (l) => l.toolLayerRestore),
  AppTool('LAYOFF', CadGlyph.layerOff, label: (l) => l.toolLayerOff),
  const AppTool('LAYON', CadGlyph.layerOn),
  const AppTool('LAYFRZ', CadGlyph.layerFreeze),
  const AppTool('LAYTHW', CadGlyph.layerThaw),
  const AppTool('LAYLCK', CadGlyph.layerLock),
  const AppTool('LAYULK', CadGlyph.layerUnlock),
  const AppTool('LAYMCUR', CadGlyph.layerCurrent),
  const AppTool('LAYCUR', CadGlyph.toCurrentLayer),
  const AppTool('SELECTSIMILAR', CadGlyph.selectSimilar),
  const AppTool('ISOLATEOBJECTS', CadGlyph.isolate, alias: 'ISOLATE'),
  const AppTool('HIDEOBJECTS', CadGlyph.hide),
  const AppTool('UNISOLATEOBJECTS', CadGlyph.show, alias: 'UNISOLATE'),
  AppTool(
    '_selectAll',
    CadGlyph.selectAll,
    label: (l) => l.selectAll,
    shortcut: LogicalKeyboardKey.keyA,
  ),
  AppTool(
    '_cut',
    CadGlyph.cut,
    label: (l) => l.cut,
    shortcut: LogicalKeyboardKey.keyX,
  ),
  AppTool(
    '_copy',
    CadGlyph.copy,
    label: (l) => l.toolCopyClip,
    shortcut: LogicalKeyboardKey.keyC,
  ),
  AppTool(
    '_paste',
    CadGlyph.paste,
    label: (l) => l.undoPaste,
    shortcut: LogicalKeyboardKey.keyV,
  ),
  const AppTool('COPYBASE', CadGlyph.copyBase),
  const AppTool('PASTEORIG', CadGlyph.pasteOriginal),

  // Inquiry.
  AppTool('_measure', CadGlyph.measure, label: (l) => l.toolMeasure),
  AppTool('AREA', CadGlyph.area, alias: 'AA', label: (l) => l.propArea),
  AppTool('LIST', CadGlyph.list, alias: 'LI', label: (l) => l.toolList),
  AppTool('ID', CadGlyph.id, label: (l) => l.toolCoordinates),
  AppTool('CAL', CadGlyph.calculator, label: (l) => l.toolCalculator),
  AppTool(
    '_find',
    CadGlyph.find,
    label: (l) => l.toolFind,
    shortcut: LogicalKeyboardKey.keyF,
  ),
  AppTool(
    '_info',
    CadGlyph.info,
    label: (l) => l.drawingInfo,
    shortcut: LogicalKeyboardKey.keyI,
  ),

  // Layouts.
  AppTool('_newLayout', CadGlyph.newLayout, label: (l) => l.toolNewLayout),
  AppTool('NEWVIEW', CadGlyph.newView, label: (l) => l.newView),
  const AppTool('VIEWBASE', CadGlyph.viewBase),
  const AppTool('VIEWPROJ', CadGlyph.viewProjected),
  const AppTool('VIEWSECTION', CadGlyph.viewSection),
  const AppTool('VIEWDETAIL', CadGlyph.viewDetail),
  const AppTool('VIEWBREAK', CadGlyph.viewBreak),
  const AppTool('VIEWEDIT', CadGlyph.viewEdit),
  const AppTool('VIEWUPDATE', CadGlyph.viewUpdate),
  const AppTool('FLATSHOT', CadGlyph.flatLines, alias: 'FSHOT'),
  const AppTool('MVIEW', CadGlyph.viewport, alias: 'MV'),
  const AppTool('VPCLIP', CadGlyph.clipViewport),
  const AppTool('VPORTS', CadGlyph.fourViews),
  const AppTool('VPALIGN', CadGlyph.alignViewports),
  const AppTool('VPSET', CadGlyph.viewportSettings),
  const AppTool('VPLAYER', CadGlyph.viewportLayers),
  AppTool('VIEWPORTS', CadGlyph.viewportPanel, label: (l) => l.ribbonViewports),
  AppTool(
    'MSPACE',
    CadGlyph.modelSpace,
    alias: 'MS',
    label: (l) => l.toolModelSpace,
  ),
  AppTool(
    'PSPACE',
    CadGlyph.paperSpace,
    alias: 'PS',
    label: (l) => l.viewportLeave,
  ),

  // Files.
  AppTool(
    '_new',
    CadGlyph.newFile,
    typed: 'NEW',
    label: (l) => l.newDrawing,
    shortcut: LogicalKeyboardKey.keyN,
  ),
  AppTool(
    '_open',
    CadGlyph.open,
    typed: 'OPEN',
    label: (l) => l.openFile,
    shortcut: LogicalKeyboardKey.keyO,
  ),
  AppTool(
    '_sample',
    CadGlyph.sampleModel,
    typed: 'SAMPLE',
    label: (l) => l.sampleModel,
  ),
  AppTool(
    '_save',
    CadGlyph.save,
    typed: 'SAVE',
    label: (l) => l.save,
    shortcut: LogicalKeyboardKey.keyS,
  ),
  AppTool('_saveDxf', CadGlyph.saveAs, label: (l) => l.saveAsDxf),
  AppTool('_saveDwg', CadGlyph.saveDwg, label: (l) => l.saveAsDwg),
  AppTool('EXPORTPDF', CadGlyph.exportPdf, label: (l) => l.exportPdf),
  AppTool(
    'PLOT',
    CadGlyph.print,
    label: (l) => l.print,
    shortcut: LogicalKeyboardKey.keyP,
  ),

  // Getting around, and what is shown.
  AppTool('_select', CadGlyph.select, label: (l) => l.toolSelect),
  AppTool('_pan', CadGlyph.pan, label: (l) => l.toolPan),
  AppTool('_zoomWindow', CadGlyph.zoomWindow, label: (l) => l.toolZoomWindow),
  AppTool(
    '_zoomExtents',
    CadGlyph.zoomExtents,
    label: (l) => l.zoomExtentsHome,
  ),
  AppTool(
    '_zoomSelection',
    CadGlyph.zoomSelection,
    alias: 'ZO',
    label: (l) => l.zoomSelection,
  ),
  AppTool('_zoomIn', CadGlyph.zoomIn, label: (l) => l.zoomIn),
  AppTool('_zoomOut', CadGlyph.zoomOut, label: (l) => l.zoomOut),
  AppTool(
    '_lineweights',
    CadGlyph.lineweights,
    label: (l) => l.showLineweights,
  ),
  AppTool('_dark', CadGlyph.darkBackground, label: (l) => l.darkBackground),
  AppTool(
    'BACKGROUND',
    CadGlyph.backgroundColors,
    label: (l) => l.backgroundColors,
  ),
  AppTool(
    '_panel',
    CadGlyph.sidePanel,
    label: (l) => l.propertiesAndLayers,
    shortcut: LogicalKeyboardKey.keyL,
  ),
  AppTool(
    '_properties',
    CadGlyph.properties,
    alias: 'PR',
    typed: 'PROPERTIES',
    label: (l) => l.propertiesTab,
    shortcut: LogicalKeyboardKey.digit1,
  ),
  AppTool(
    '_layers',
    CadGlyph.layerPanel,
    alias: 'LA',
    typed: 'LAYER',
    label: (l) => l.layersTab,
  ),
  AppTool(
    '_commandLine',
    CadGlyph.commandLine,
    label: (l) => l.commandLinePanel,
  ),
  AppTool('_resetPanels', CadGlyph.resetPanels, label: (l) => l.dockReset),

  AppTool('3DHISTORY', CadGlyph.historyTree, label: (l) => l.history3d),

  // Seen from, and drawn as.
  AppTool('3DORBIT', CadGlyph.orbit, alias: '3DO', label: (l) => l.view3d),
  AppTool('PLAN', CadGlyph.plan, label: (l) => l.backToPlan),
  AppTool('TOP', CadGlyph.viewTop, label: (l) => l.sheetViewTop),
  AppTool('BOTTOM', CadGlyph.viewBottom, label: (l) => l.viewBottom),
  AppTool('FRONT', CadGlyph.viewFront, label: (l) => l.sheetViewFront),
  AppTool('BACK', CadGlyph.viewBack, label: (l) => l.viewBack),
  AppTool('LEFT', CadGlyph.viewLeft, label: (l) => l.viewLeft),
  AppTool('RIGHT', CadGlyph.viewRight, label: (l) => l.sheetViewRight),
  AppTool('SWISO', CadGlyph.viewSouthwest, label: (l) => l.viewSouthwest),
  AppTool('SEISO', CadGlyph.viewSoutheast, label: (l) => l.viewSoutheast),
  AppTool('NEISO', CadGlyph.viewNortheast, label: (l) => l.viewNortheast),
  AppTool('NWISO', CadGlyph.viewNorthwest, label: (l) => l.viewNorthwest),
  AppTool('PERSPECTIVE', CadGlyph.perspective, label: (l) => l.viewPerspective),
  const AppTool('3DCLIP', CadGlyph.cutView, alias: 'DVIEW'),
  const AppTool('LIGHT', CadGlyph.light, alias: 'LIGHTS'),
  AppTool(
    'VSWIREFRAME',
    CadGlyph.styleWireframe,
    label: (l) => l.styleWireframe,
  ),
  AppTool('VSHIDDEN', CadGlyph.styleHidden, label: (l) => l.styleHidden),
  AppTool('VSSHADED', CadGlyph.styleShaded, label: (l) => l.styleShaded),
  AppTool(
    'VSSHADEDEDGES',
    CadGlyph.styleShadedEdges,
    label: (l) => l.styleShadedWithEdges,
  ),

  AppTool(
    'VSREALISTIC',
    CadGlyph.styleRealistic,
    label: (l) => l.styleRealistic,
  ),
  AppTool(
    'VSCONCEPTUAL',
    CadGlyph.styleConceptual,
    label: (l) => l.styleConceptual,
  ),
  AppTool('VSGRAY', CadGlyph.styleGrays, label: (l) => l.styleShadesOfGray),
  AppTool('VSXRAY', CadGlyph.styleXray, label: (l) => l.styleXRay),
  AppTool('VSSKETCHY', CadGlyph.styleSketchy, label: (l) => l.styleSketchy),

  // Any object in space.
  const AppTool('3DMOVE', CadGlyph.move3d, alias: '3M'),
  const AppTool('3DROTATE', CadGlyph.rotate3d, alias: '3R'),
  AppTool('ROTATE3D', CadGlyph.rotateAxis, label: (l) => l.ribbonRotateAxis),
  const AppTool('3DSCALE', CadGlyph.scale3d, alias: '3S'),
  const AppTool('MIRROR3D', CadGlyph.mirror3d, alias: '3DMIRROR'),
  const AppTool('3DARRAY', CadGlyph.array3d, alias: '3A'),

  // Sketches and assemblies.
  AppTool('SKETCH', CadGlyph.sketch, label: (l) => l.sketch),
  AppTool('ASSEMBLY', CadGlyph.mate, label: (l) => l.assemblyFit),
  AppTool('ASSEMBLYMOVE', CadGlyph.assemble, label: (l) => l.assemblyDrag),
  AppTool(
    'INTERFERE',
    CadGlyph.clash,
    alias: 'INF',
    label: (l) => l.assemblyClashes,
  ),

  // Solids.
  AppTool('SOLIDS', CadGlyph.solids, alias: '3D', label: (l) => l.solids),
  AppTool('BOX', CadGlyph.box, label: (l) => l.solidBox),
  AppTool('WEDGE', CadGlyph.wedge, alias: 'WE', label: (l) => l.solidWedge),
  AppTool(
    'CYLINDER',
    CadGlyph.cylinder,
    alias: 'CYL',
    label: (l) => l.solidCylinder,
  ),
  AppTool('CONE', CadGlyph.cone, label: (l) => l.solidCone),
  AppTool('SPHERE', CadGlyph.sphere, label: (l) => l.solidSphere),
  AppTool('TORUS', CadGlyph.torus, alias: 'TOR', label: (l) => l.solidTorus),
  const AppTool('EXTRUDE', CadGlyph.extrude, alias: 'EXT'),
  const AppTool('REVOLVE', CadGlyph.revolve, alias: 'REV'),
  const AppTool('SWEEP', CadGlyph.sweep),
  const AppTool('HELIX', CadGlyph.helix),
  const AppTool('LOFT', CadGlyph.loft),
  const AppTool('PRESSPULL', CadGlyph.pressPull, alias: 'PULL'),
  const AppTool('SHELL', CadGlyph.shell, alias: 'HOLLOW'),
  const AppTool('MATERIAL', CadGlyph.material, alias: 'MAT'),
  AppTool('UNION', CadGlyph.union, alias: 'UNI', label: (l) => l.solidUnion),
  AppTool(
    'SUBTRACT',
    CadGlyph.subtract,
    alias: 'SU',
    label: (l) => l.solidSubtraction,
  ),
  AppTool(
    'INTERSECT',
    CadGlyph.intersect,
    alias: 'IN',
    label: (l) => l.solidIntersection,
  ),
  AppTool('FILLETEDGE', CadGlyph.filletEdge, label: (l) => l.toolFilletEdge),
  AppTool('CHAMFEREDGE', CadGlyph.chamferEdge, label: (l) => l.toolChamferEdge),
  AppTool('THREAD', CadGlyph.thread, label: (l) => l.toolThread),

  // Sheet metal.
  AppTool('SMNEW', CadGlyph.newSheetMetal, label: (l) => l.sheetNewPart),
  AppTool('SMSKETCH', CadGlyph.sheetSketch, label: (l) => l.sketchEdit),
  const AppTool('SMRULED', CadGlyph.ruledShell),
  AppTool('SMFLANGE', CadGlyph.flange, label: (l) => l.sheetAddFlange),
  AppTool('SMADDEDGE', CadGlyph.addEdge, label: (l) => l.sheetAddEdge),
  AppTool('SMHEM', CadGlyph.hem, label: (l) => l.sheetAddHem),
  AppTool('SMJOG', CadGlyph.jog, label: (l) => l.sheetAddJog),
  AppTool('SMBEND', CadGlyph.bend, label: (l) => l.sheetAddBend),
  AppTool('SMSTIFFENER', CadGlyph.stiffener, label: (l) => l.sheetAddStiffener),
  AppTool('SMCORNERS', CadGlyph.closeCorner, label: (l) => l.sheetCloseCorners),
  AppTool('SMHOLE', CadGlyph.holeRound, label: (l) => l.sheetRoundHole),
  AppTool(
    'SMCUTOUT',
    CadGlyph.holeRectangular,
    label: (l) => l.sheetRectangularHole,
  ),
  AppTool('SMSTAMP', CadGlyph.stampRound, label: (l) => l.sheetRoundStamp),
  AppTool(
    'SMSTAMPRECT',
    CadGlyph.stampRectangular,
    label: (l) => l.sheetRectangularStamp,
  ),
  AppTool('SMLOUVRE', CadGlyph.louvre, label: (l) => l.sheetAddLouvre),
  AppTool('SMBEAD', CadGlyph.bead, label: (l) => l.sheetAddBead),
  AppTool('SMFLAT', CadGlyph.placeFlat, label: (l) => l.sheetFlatPattern),
  AppTool(
    'SMDRAWING',
    CadGlyph.workshopDrawing,
    label: (l) => l.workshopDrawing,
  ),
  AppTool('SMEXPORT', CadGlyph.exportSheet, label: (l) => l.sheetExport),
  AppTool(
    'LASERCUT',
    CadGlyph.lasercut,
    alias: 'LC',
    label: (l) => l.lasercutFile,
  ),
  AppTool(
    'SHEETMETAL',
    CadGlyph.sheetMetal,
    alias: 'SM',
    label: (l) => l.sheetMetal,
  ),
];

List<AppTool> _named(String commands) => [
  for (final n in commands.split(' ')) tools[n]!,
];

/// The drawing commands in the context menu.
final drawItems = _named(
  'LINE PLINE CIRCLE ARC RECTANG ELLIPSE POLYGON TEXT MTEXT POINT DIMLINEAR '
  'LEADER HATCH BLOCK INSERT BEDIT ATTDEF',
);

/// Commands for layouts only.
final layoutItems = _named(
  'MVIEW VPORTS VPALIGN VPCLIP VPSET VPLAYER VIEWBASE VIEWPROJ VIEWSECTION '
  'VIEWDETAIL VIEWBREAK VIEWEDIT VIEWUPDATE',
);

final modifyItems = _named(
  'MOVE COPY ROTATE SCALE MIRROR OFFSET STRETCH TRIM EXTEND FILLET CHAMFER '
  'BREAK ARRAY JOIN EXPLODE MATCHPROP ERASE',
);
