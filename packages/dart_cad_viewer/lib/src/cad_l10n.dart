import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../l10n/dart_cad_viewer_localizations.dart';
import '../l10n/dart_cad_viewer_localizations_en.dart';
import 'cad_view_controller.dart';

/// The viewer's strings for [context], falling back to English when the
/// host never registered [DartCadViewerLocalizations.delegate] - so the
/// widgets work out of the box, and hosts opt into translations by adding
/// the delegate to their app.
DartCadViewerLocalizations cadL10n(BuildContext context) =>
    Localizations.of<DartCadViewerLocalizations>(
      context,
      DartCadViewerLocalizations,
    ) ??
    cadEnglish;

/// English strings, for code that runs without a [BuildContext] (a
/// [CadViewController] before a [CadView] gives it the ambient locale).
final DartCadViewerLocalizations cadEnglish = DartCadViewerLocalizationsEn();

final _numberFormats = <(String, int), NumberFormat>{};

/// [v] with exactly [digits] decimals, in [locale]'s digits and decimal
/// separator, without grouping (for readouts; typed input stays ASCII).
String formatDecimal(double v, int digits, String locale) {
  final f = _numberFormats.putIfAbsent((locale, digits), () {
    final f = NumberFormat('0', locale);
    return f
      ..minimumFractionDigits = digits
      ..maximumFractionDigits = digits;
  });
  return f.format(v);
}

/// AutoCAD's label for an object snap mode.
String osnapLabel(CadOsnapMode m, DartCadViewerLocalizations s) => switch (m) {
  CadOsnapMode.endpoint => s.osnapEndpoint,
  CadOsnapMode.midpoint => s.osnapMidpoint,
  CadOsnapMode.center => s.osnapCenter,
  CadOsnapMode.quadrant => s.osnapQuadrant,
  CadOsnapMode.node => s.osnapNode,
  CadOsnapMode.insertion => s.osnapInsertion,
  CadOsnapMode.intersection => s.osnapIntersection,
  CadOsnapMode.perpendicular => s.osnapPerpendicular,
  CadOsnapMode.tangent => s.osnapTangent,
  CadOsnapMode.nearest => s.osnapNearest,
};

/// The object type of [e], as the Properties palette names it.
String entityTypeLabel(CadEntity e, DartCadViewerLocalizations s) =>
    switch (e) {
      CadLine() => s.entityLine,
      CadPoint() => s.entityPoint,
      CadCircle() => s.entityCircle,
      CadArc() => s.entityArc,
      CadEllipse() => s.entityEllipse,
      CadPolyline(:final is3d) => is3d ? s.entity3dPolyline : s.entityPolyline,
      CadSolid() => s.entitySolid,
      CadFace() => s.entity3dFace,
      CadSpline() => s.entitySpline,
      CadAttributeDefinition() => s.entityAttributeDefinition,
      CadText() => s.entityText,
      CadMText() => s.entityMText,
      CadInsert(:final block) =>
        block.startsWith('*D') || block.startsWith('*d')
            ? s.entityDimension
            : s.entityBlockReference,
      CadDimension() => s.entityDimension,
      CadViewport() => s.entityViewport,
      CadHatch() => s.entityHatch,
      CadLeader() => s.entityLeader,
      CadImage() => s.entityImage,
      CadRay(:final bothWays) =>
        bothWays ? s.entityConstructionLine : s.entityRay,
      CadWipeout() => s.entityWipeout,
      CadMLine() => s.entityMultiline,
      CadTolerance() => s.entityTolerance,
    };

/// Display name of a draw or modify command (tool palette, Undo labels);
/// the English [command] name for any other.
String commandLabel(String command, DartCadViewerLocalizations s) =>
    switch (command) {
      'LINE' => s.commandLine,
      'SCANALIGN' => s.commandScanAlign,
      'SCANSLICE' => s.commandScanSlice,
      'PLINE' => s.commandPolyline,
      'CIRCLE' => s.commandCircle,
      'ARC' => s.commandArc,
      'RECTANG' => s.commandRectangle,
      'ELLIPSE' => s.entityEllipse,
      'POLYGON' => s.commandPolygon,
      'TEXT' => s.commandText,
      'MTEXT' => s.entityMText,
      'POINT' => s.commandPoint,
      'DIMLINEAR' ||
      'DIMALIGNED' ||
      'DIMRADIUS' ||
      'DIMDIAMETER' ||
      'DIMANGULAR' ||
      'DIMORDINATE' ||
      'DIMCONTINUE' ||
      'DIMBASELINE' => s.commandDimension,
      'LEADER' => s.entityLeader,
      'HATCH' => s.commandHatch,
      'MVIEW' => s.entityViewport,
      'VPCLIP' => s.commandClipViewport,
      'VPSET' => s.commandViewportSettings,
      'MOVE' || '3DMOVE' => s.commandMove,
      'COPY' => s.commandCopy,
      'COPYCLIP' => s.commandCopy,
      'CUTCLIP' => s.commandCut,
      'COPYBASE' => s.commandCopyBase,
      'PASTECLIP' => s.commandPaste,
      'PASTEORIG' => s.commandPasteOriginal,
      'ROTATE' || '3DROTATE' || 'ROTATE3D' => s.commandRotate,
      'SCALE' || '3DSCALE' => s.commandScale,
      'MIRROR' || 'MIRROR3D' => s.commandMirror,
      'OFFSET' => s.commandOffset,
      'STRETCH' => s.commandStretch,
      'TRIM' => s.commandTrim,
      'EXTEND' => s.commandExtend,
      'FILLET' => s.commandFillet,
      'CHAMFER' => s.commandChamfer,
      'BREAK' => s.commandBreak,
      'ARRAY' || 'ARRAYPOLAR' || '3DARRAY' => s.commandArray,
      'PEDIT' => s.commandPedit,
      'JOIN' => s.commandJoin,
      'LENGTHEN' => s.commandLengthen,
      'DIVIDE' => s.commandDivide,
      'MEASURE' => s.commandMeasure,
      'ALIGN' => s.commandAlign,
      'SPLINE' => s.entitySpline,
      'XLINE' => s.entityConstructionLine,
      'RAY' => s.entityRay,
      'DONUT' => s.commandDonut,
      'REVCLOUD' => s.commandCloud,
      'OVERKILL' => s.commandOverkill,
      'PURGE' => s.commandPurge,
      'VIEWBASE' => s.commandViewBase,
      'VIEWPROJ' => s.commandViewProj,
      'FLATSHOT' => s.commandFlatshot,
      'EXTRUDE' => s.commandExtrude,
      'REVOLVE' => s.commandRevolve,
      'SWEEP' => s.commandSweep,
      'HELIX' => s.commandHelix,
      'LOFT' => s.commandLoft,
      'UNION' => s.commandUnion,
      'SUBTRACT' => s.commandSubtract,
      'INTERSECT' => s.commandIntersect,
      'EXPLODE' => s.commandExplode,
      'MATCHPROP' => s.commandMatchProperties,
      'ERASE' => s.commandErase,
      'ATTDEF' => s.commandAttribute,
      'SELECTSIMILAR' => s.commandSelectSimilar,
      'ISOLATEOBJECTS' => s.commandIsolateObjects,
      'HIDEOBJECTS' => s.commandHideObjects,
      'UNISOLATEOBJECTS' => s.commandShowHidden,
      'BLOCK' => s.commandBlock,
      'INSERT' => s.commandInsert,
      'BEDIT' => s.commandEditBlock,
      'ATTSYNC' => s.commandUpdateAttributes,
      _ => command,
    };

/// One-line help for a command in [commandHelp]; the English text for
/// any other.
String commandDescription(String name, DartCadViewerLocalizations s) =>
    switch (name) {
      'LINE' => s.helpLine,
      'PLINE' => s.helpPline,
      'CIRCLE' => s.helpCircle,
      'ARC' => s.helpArc,
      'RECTANG' => s.helpRectang,
      'ELLIPSE' => s.helpEllipse,
      'POLYGON' => s.helpPolygon,
      'TEXT' => s.helpText,
      'MTEXT' => s.helpMtext,
      'POINT' => s.helpPoint,
      'ATTDEF' => s.helpAttdef,
      'BLOCK' => s.helpBlock,
      'INSERT' => s.helpInsert,
      'BEDIT' => s.helpBedit,
      'BCLOSE' => s.helpBclose,
      'ATTSYNC' => s.helpAttsync,
      'DIMLINEAR' => s.helpDimlinear,
      'DIMALIGNED' => s.helpDimaligned,
      'DIMRADIUS' => s.helpDimradius,
      'DIMDIAMETER' => s.helpDimdiameter,
      'DIMANGULAR' => s.helpDimangular,
      'DIMORDINATE' => s.helpDimordinate,
      'DIMCONTINUE' => s.helpDimcontinue,
      'DIMBASELINE' => s.helpDimbaseline,
      'LEADER' => s.helpLeader,
      'HATCH' => s.helpHatch,
      'MVIEW' => s.helpMview,
      'VPCLIP' => s.helpVpclip,
      'VPSET' => s.helpVpset,
      'STRETCH' => s.helpStretch,
      'MATCHPROP' => s.helpMatchprop,
      'PEDIT' => s.helpPedit,
      'JOIN' => s.helpJoin,
      'MOVE' => s.helpMove,
      '3DMOVE' => s.helpMove3d,
      '3DROTATE' => s.helpRotate3d,
      'ROTATE3D' => s.helpRotateAxis,
      '3DSCALE' => s.helpScale3d,
      'MIRROR3D' => s.helpMirror3d,
      '3DARRAY' => s.helpArray3d,
      'COPY' => s.helpCopy,
      'COPYCLIP' => s.helpCopyclip,
      'CUTCLIP' => s.helpCutclip,
      'COPYBASE' => s.helpCopybase,
      'PASTECLIP' => s.helpPasteclip,
      'PASTEORIG' => s.helpPasteorig,
      'ROTATE' => s.helpRotate,
      'SCALE' => s.helpScale,
      'MIRROR' => s.helpMirror,
      'OFFSET' => s.helpOffset,
      'TRIM' => s.helpTrim,
      'EXTEND' => s.helpExtend,
      'FILLET' => s.helpFillet,
      'CHAMFER' => s.helpChamfer,
      'BREAK' => s.helpBreak,
      'LENGTHEN' => s.helpLengthen,
      'DIVIDE' => s.helpDivide,
      'MEASURE' => s.helpMeasure,
      'ALIGN' => s.helpAlign,
      'SPLINE' => s.helpSpline,
      'XLINE' => s.helpXline,
      'RAY' => s.helpRay,
      'DONUT' => s.helpDonut,
      'REVCLOUD' => s.helpCloud,
      'OVERKILL' => s.helpOverkill,
      'PURGE' => s.helpPurge,
      'VIEWBASE' => s.helpViewBase,
      'VIEWPROJ' => s.helpViewProj,
      'FLATSHOT' => s.helpFlatshot,
      'EXTRUDE' => s.helpExtrude,
      'REVOLVE' => s.helpRevolve,
      'SWEEP' => s.helpSweep,
      'HELIX' => s.helpHelix,
      'LOFT' => s.helpLoft,
      'UNION' => s.helpUnion,
      'SUBTRACT' => s.helpSubtract,
      'INTERSECT' => s.helpIntersect,
      'LIST' => s.helpList,
      'ID' => s.helpId,
      'CAL' => s.helpCal,
      'EXPLODE' => s.helpExplode,
      'ARRAY' => s.helpArray,
      'ARRAYPOLAR' => s.helpArraypolar,
      'ERASE' => s.helpErase,
      'UNDO' => s.helpUndo,
      'REDO' => s.helpRedo,
      'ZOOM' => s.helpZoom,
      'DIST' => s.helpDist,
      'SCANALIGN' => s.helpScanAlign,
      'SCANSLICE' => s.helpScanSlice,
      'AREA' => s.helpArea,
      'MSPACE' => s.helpMspace,
      'PSPACE' => s.helpPspace,
      'FIND' => s.helpFind,
      'SELECTSIMILAR' => s.helpSelectSimilar,
      'ISOLATEOBJECTS' => s.helpIsolateObjects,
      'HIDEOBJECTS' => s.commandHideObjects,
      'UNISOLATEOBJECTS' => s.commandShowHidden,
      'LAYISO' => s.helpLayiso,
      'LAYUNISO' => s.helpLayuniso,
      'LAYOFF' => s.helpLayoff,
      _ => name,
    };

/// Display label of a command option. Options are named by their English
/// keyword (whose capital letters select it); this is what the user reads.
String keywordLabel(String keyword, DartCadViewerLocalizations s) =>
    switch (keyword) {
      'Xaxis' => s.keywordXaxis,
      'Yaxis' => s.keywordYaxis,
      'Zaxis' => s.keywordZaxis,
      'Free' => s.keywordFree,
      'View' => s.keywordView,
      'Polar' => s.keywordPolar,
      'Close' => s.keywordClose,
      'Automatic' => s.keywordAutomatic,
      'Upright' => s.keywordUpright,
      'Level' => s.keywordLevel,
      'Thickness' => s.keywordThickness,
      'Undo' => s.keywordUndo,
      'Original' => s.keywordOriginal,
      'Block' => s.commandBlock,
      'Yes' => s.keywordYes,
      'No' => s.keywordNo,
      'Radius' => s.keywordRadius,
      'Center' => s.keywordCenter,
      'Edge' => s.keywordEdge,
      'Inscribed' => s.keywordInscribed,
      'Circumscribed' => s.keywordCircumscribed,
      'Height' => s.keywordHeight,
      'Distance' => s.keywordDistance,
      'First' => s.keywordFirst,
      'Solid' => s.keywordSolid,
      'Lines' => s.keywordLines,
      'Cross' => s.keywordCross,
      'Object' => s.keywordObject,
      'Taper' => s.keywordTaper,
      'Turns' => s.keywordTurns,
      'Pitch' => s.keywordPitch,
      'Left-hand' => s.keywordLeftHand,
      'Right-hand' => s.keywordRightHand,
      'Point' => s.entityPoint,
      'All' || 'ALL' => s.keywordAll,
      'Last' => s.keywordLast,
      'Previous' => s.keywordPrevious,
      'Fence' => s.keywordFence,
      'Fit' => s.keywordFit,
      'Base' => s.keywordBase,
      'eXit' => s.keywordExit,
      'Settings' => s.keywordSettings,
      'Off' => s.keywordOff,
      'On' => s.keywordOn,
      'Unlock' => s.keywordUnlock,
      'Top' => s.viewTop,
      'Bottom' || 'BOttom' => s.viewBottom,
      'Front' => s.viewFront,
      'bAck' || 'BAck' => s.viewBack,
      'Left' => s.viewLeft,
      'Right' => s.viewRight,
      'SW' => s.viewSouthwest,
      'SE' => s.viewSoutheast,
      'NE' => s.viewNortheast,
      'NW' => s.viewNorthwest,
      'Current' => s.viewCurrent,
      'Lock' => s.keywordLock,
      'Layer' => s.keywordLayer,
      'Color' => s.keywordColor,
      'lineType' => s.keywordLinetype,
      'lineWeight' => s.keywordLineweight,
      'Name' => s.keywordName,
      'Arc' => s.commandArc,
      'Line' => s.commandLine,
      'Copy' => s.commandCopy,
      'Ttr' => s.keywordTwoTangents,
      '3T' => s.keywordThreeTangents,
      'Area' => s.keywordArea,
      'Dimensions' => s.keywordDimensions,
      'Chamfer' => s.commandChamfer,
      'Fillet' => s.commandFillet,
      'Rotate' => s.commandRotate,
      'Scale' => s.commandScale,
      'Angle' => s.keywordAngle,
      'Delta' => s.keywordDelta,
      'Dynamic' => s.keywordDynamic,
      'Percent' => s.keywordPercent,
      'Total' => s.keywordTotal,
      'Horizontal' => s.keywordHorizontal,
      'Vertical' => s.keywordVertical,
      'Bisect' => s.keywordBisect,
      'ArcLength' => s.keywordArcLength,
      'Rectangular' => s.keywordRectangular,
      'Polygonal' => s.keywordPolygonal,
      'Delete' => s.keywordDelete,
      'Blocks' => s.keywordBlocks,
      'LAyers' => s.keywordLayers,
      'LInetypes' => s.keywordLinetypes,
      'TextStyles' => s.keywordTextStyles,
      'DimStyles' => s.keywordDimStyles,
      'Through' => s.keywordThrough,
      'Method' => s.keywordMethod,
      'FitPoints' => s.keywordFitPoints,
      'Control' => s.keywordControl,
      'Offset' => s.commandOffset,
      'Open' => s.keywordOpen,
      'Decurve' => s.keywordDecurve,
      'Reverse' => s.keywordReverse,
      'AddVertex' => s.keywordAddVertex,
      'RemoveVertex' => s.keywordRemoveVertex,
      'Multiple' => s.keywordMultiple,
      'Join' => s.commandJoin,
      'Polyline' => s.entityPolyline,
      'Spline' => s.entitySpline,
      'Diameter' => s.keywordDiameter,
      'Direction' => s.keywordDirection,
      'Halfwidth' => s.keywordHalfwidth,
      'Length' => s.keywordLength,
      'Points' => s.keywordPoints,
      'Reference' => s.keywordReference,
      'Second' => s.keywordSecond,
      'Width' => s.keywordWidth,
      'aliGned' => s.keywordAligned,
      'Angular' => s.keywordAngular,
      'Ordinate' => s.keywordOrdinate,
      'Continue' => s.keywordContinue,
      'Baseline' => s.keywordBaseline,
      'Select' => s.keywordSelect,
      'Style' => s.keywordStyle,
      'Xdatum' => s.keywordXdatum,
      'Ydatum' => s.keywordYdatum,
      'Orientation' => s.keywordOrientation,
      'Hidden' => s.keywordHidden,
      'Tangent' => s.keywordTangent,
      'Third' => s.keywordThirdAngle,
      'FirstAngle' => s.keywordFirstAngle,
      'SWiso' => s.keywordSwIso,
      'SEiso' => s.keywordSeIso,
      'NEiso' => s.keywordNeIso,
      'NWiso' => s.keywordNwIso,
      _ => keyword,
    };

/// Name of a hatch pattern.
String hatchPatternLabel(CadHatchPattern p, DartCadViewerLocalizations s) =>
    switch (p) {
      CadHatchPattern.solid => s.keywordSolid,
      CadHatchPattern.lines => s.keywordLines,
      CadHatchPattern.cross => s.keywordCross,
    };

/// The tab label of a space: model space translated, layouts by name.
String spaceLabel(CadSpace space, DartCadViewerLocalizations s) =>
    switch (space) {
      CadModelSpace() => s.modelSpace,
      CadLayoutSpace(:final layout) => layout.name,
      CadBlockSpace(:final name) => s.blockSpace(name),
    };

/// AutoCAD's name for ByLayer, ByBlock and index colours 1 to 9; null for
/// other colours.
String? colorLabel(CadColor c, DartCadViewerLocalizations s) => switch (c) {
  CadByLayer() => s.colorByLayer,
  CadByBlock() => s.colorByBlock,
  CadIndexColor(:final index) => switch (index) {
    1 => s.colorRed,
    2 => s.colorYellow,
    3 => s.colorGreen,
    4 => s.colorCyan,
    5 => s.colorBlue,
    6 => s.colorMagenta,
    7 => s.colorWhite,
    8 => s.colorGray,
    9 => s.colorLightGray,
    _ => null,
  },
  CadTrueColor() => null,
};
