import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_fit/cad_fit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart' show ScanSlice, lieOf, sliceScan;
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart' show compute;

import '../l10n/dart_cad_viewer_localizations.dart';
import 'cad_ghost.dart';
import 'cad_l10n.dart';
import 'cad_handles.dart';
import 'cad_hold.dart';
import 'cad_lens.dart';
import 'cad_scan_compare.dart';
import 'cad_scan_slice.dart';
import 'cad_scans.dart' show scanPlace, surfaceOf;
import 'cad_view_controller.dart';
import 'outlines.dart';
import 'sums.dart';
import 'view_dimensions.dart';

part 'cad_commands_cut.dart';
part 'cad_commands_draw.dart';
part 'cad_commands_edit.dart';
part 'cad_commands_light.dart';
part 'cad_commands_material.dart';
part 'cad_commands_paste.dart';
part 'cad_commands_scan.dart';
part 'cad_commands_solid.dart';
part 'cad_commands_space.dart';
part 'cad_commands_view.dart';
part 'cad_commands_viewport.dart';
part 'cad_commands_xref.dart';

CadVec3 _v(Offset p) => CadVec3(p.dx, p.dy);

/// An AutoCAD-style command: a sequence of prompts answered with picked
/// points, typed values or keywords. Commands drive [CadViewController]
/// edits and supply previews for the cursor position.
abstract class CadCommand {
  CadCommand(this.c);

  final CadViewController c;

  /// The controller's strings: prompts, notes and Undo labels follow the
  /// UI language.
  DartCadViewerLocalizations get s => c.strings;

  /// Upper-case command name, shown on the command line. Command names
  /// stay English in every language, as AutoCAD's international editions
  /// accept them.
  String get name;

  /// What the command wants next, in the UI language.
  String get prompt;

  /// What the last step found out, for commands that measure. Shown by the
  /// cursor and with the prompt on phones; the history has it too.
  String? get result => null;

  /// The command's own options, by their English names (typed by [keyFor],
  /// any longer start of the name or in full); [keywordLabel] gives what to
  /// show.
  List<String> get keywords => const [];

  /// The least to type for the option [name], which [keyword] is called
  /// with: its capital letters, unless another option needs those.
  String keyFor(String name) => keywordKey(name);

  /// Everything the prompt offers now: [keywords], and while [selecting]
  /// the ways to select.
  List<String> get options => selecting
      ? [if (!c.placingSelection) ...keywords, ...c.selectionOptions]
      : keywords;

  /// Point rubber bands and ortho measure from, and typed relative
  /// coordinates are relative to.
  Offset? get base => null;

  /// Point typed relative coordinates start from, when that isn't what
  /// rubber bands and ortho measure from.
  Offset? get lastPoint => base;

  /// True while the command is collecting a selection (clicks select).
  bool get selecting => false;

  /// Whether [e] is a kind of object this works on. Others can't be picked
  /// or highlighted, so that they aren't in the way.
  bool canPick(CadEntity e) => true;

  /// True when the next input is free text (TEXT contents).
  bool get acceptsText => false;

  /// True when the next click picks an object rather than a point: no
  /// object snap, and the pick box shows.
  bool get picksObjects => false;

  /// True when the next click only has to land inside an area: where it is
  /// counts, so no object snap, ortho or grid moves it.
  bool get picksInside => false;

  /// Whether points snap to the objects near them.
  bool get snaps => true;

  /// True when the next click is on something in space, a scan or a part,
  /// which goes to [surface].
  bool get picksSurface => false;

  /// A click on what [hit] says, while [picksSurface].
  void surface(CadSceneHit hit) {}

  /// Whether what it draws lies as high as the first point clicked, when the
  /// drawing is turned in space. Everything is drawn level.
  bool get atHeight => false;

  /// Whether each of its points has a height of its own, which
  /// [CadViewController.height] is when [point] is called. Otherwise all are
  /// as high as the first.
  bool get inSpace => false;

  /// With [inSpace], where [base] and [lastPoint] are.
  CadVec3? get baseInSpace => null;
  CadVec3? get lastInSpace => baseInSpace;

  /// With [inSpace], what the next point is kept to.
  CadHold? get hold => null;

  /// The handles it offers while the drawing is turned in space, and where.
  (CadVec3, Set<CadHandleKind>)? get handles => null;

  /// Whether it began by taking hold of a handle.
  bool get byHandle => false;

  /// One of [handles] was clicked.
  void takeHandle(CadHandle h) {}

  /// For a command that places things in space: how high a point is where
  /// nothing is seen while the drawing is turned. A typed Z counts then, and
  /// [CadViewController.height] has that of the point given.
  double? get restHeight => null;

  /// Objects that aren't in the drawing yet and follow the pointer, shown
  /// as they will look.
  CadGhost? get ghost => null;

  /// What takes [ghost] to where it goes with the pointer at [cursor], as
  /// high as [height].
  CadMatrix ghostMatrix(Offset cursor, double height) => CadMatrix.identity;

  bool _done = false;

  /// Finished or cancelled; the controller drops it.
  bool get done => _done;

  void finish() => _done = true;

  void point(Offset p) {}

  /// The pointer is at [p], for a command that shows more than [preview]
  /// does while it moves.
  void moved(CadPointer p) {}

  /// Given up before it was finished.
  void cancelled() {}

  /// Called once the controller has made this the running command.
  void started() {}

  /// A bare number. Commands waiting for a point from [base] treat it as
  /// a distance along the cursor direction (direct distance entry), or from
  /// the point the cursor is tracking from.
  bool value(double v) {
    final tracks = c.pointer.value?.tracks ?? const [];
    if (tracks.length == 1 && c.pointer.value?.polarAngle == null) {
      point(tracks.single.from + tracks.single.direction * v);
      return true;
    }
    final b = base;
    final cur = c.cursorWorld;
    if (b == null || cur == null) return false;
    final d = cur - b;
    if (d.distance == 0) return false;
    point(b + d / d.distance * v);
    return true;
  }

  /// Picks an option by its capital letters (see [keywordKey]).
  bool keyword(String k) => false;

  void text(String t) {}

  /// Enter, Space or right-click: accept and finish by default.
  void enter() => finish();

  /// Entities to draw at the cursor (rubber band shapes).
  List<CadEntity> preview(Offset cursor) => const [];

  /// Transform to draw the selection with at the cursor (move, rotate...).
  CadMatrix? previewMatrix(Offset cursor) => null;

  /// Whether [previewMatrix] moves the selection itself, and what is fitted
  /// to it along, instead of copies.
  bool get carries => false;

  /// Live value next to the cursor (length, angle, radius).
  String? readout(Offset cursor) {
    final b = base;
    if (b == null) return null;
    final d = cursor - b;
    final a = (math.atan2(d.dy, d.dx) * 180 / math.pi + 360) % 360;
    return '${c.formatLength(d.distance)} < ${a.toStringAsFixed(1)}°';
  }
}

/// What to type for option [keyword]: its capital letters (`eXit` is X,
/// `WPolygon` is WP).
String keywordKey(String keyword) => RegExp('[A-Z]+').firstMatch(keyword)![0]!;

/// The command that dragging the handle [h] is, with the pointer at [from]
/// on what it is kept to.
CadCommand commandForHandle(
  CadViewController c,
  CadHandle h,
  CadHold hold,
  CadVec3 from,
) => switch (h.kind) {
  CadHandleKind.move ||
  CadHandleKind.slide => MoveCommand(c, along: true)..grab(hold, from, hold.at),
  CadHandleKind.turn => SpinCommand(c)..grab(hold.at, h.direction, from),
  CadHandleKind.size => ScaleCommand(
    c,
    name: '3DSCALE',
  )..grab(hold, from, hold.at),
};

/// Looks up a command by name or alias (AutoCAD's defaults).
CadCommand? commandFor(String name, CadViewController c) =>
    switch (name.trim().toUpperCase()) {
      'L' || 'LINE' => LineCommand(c),
      'PL' || 'PLINE' || 'POLYLINE' => PolylineCommand(c),
      'C' || 'CIRCLE' => CircleCommand(c),
      'A' || 'ARC' => ArcCommand(c),
      'REC' || 'RECTANG' || 'RECTANGLE' => RectangleCommand(c),
      'T' || 'DT' || 'TEXT' || 'DTEXT' => TextCommand(c),
      'B' || 'BLOCK' || 'BMAKE' => BlockCommand(c),
      '-XREF' || '-XR' => XrefCommand(c),
      'I' || 'INSERT' || 'DDINSERT' => InsertCommand(c),
      'BE' || 'BEDIT' => BlockEditCommand(c),
      'BC' || 'BCLOSE' => BlockCloseCommand(c),
      'ATTSYNC' => AttributeSyncCommand(c),
      'ATT' || 'ATTDEF' => AttributeDefinitionCommand(c),
      'EL' || 'ELLIPSE' => EllipseCommand(c),
      'POL' || 'POLYGON' => PolygonCommand(c),
      'MT' || 'MTEXT' => MTextCommand(c),
      'PO' || 'POINT' => PointCommand(c),
      'M' || 'MOVE' => MoveCommand(c),
      'CO' || 'CP' || 'COPY' => MoveCommand(c, copy: true),
      '3M' || '3DMOVE' => MoveCommand(c, along: true),
      '3R' || '3DROTATE' => SpinCommand(c),
      'ROTATE3D' => SpinCommand(c, axisFirst: true),
      '3S' || '3DSCALE' => ScaleCommand(c, name: '3DSCALE'),
      '3DMIRROR' || 'MIRROR3D' => MirrorPlaneCommand(c),
      '3A' || '3DARRAY' => SpaceArrayCommand(c),
      'COPYCLIP' => CopyClipCommand(c),
      'CUTCLIP' => CopyClipCommand(c, cut: true),
      'COPYBASE' => CopyClipCommand(c, askBase: true),
      'PASTECLIP' => PasteCommand(c),
      'PASTEORIG' || 'PASTEORIGIN' => PasteCommand(c, original: true),
      'RO' || 'ROTATE' => RotateCommand(c),
      'SC' || 'SCALE' => ScaleCommand(c),
      'MI' || 'MIRROR' => MirrorCommand(c),
      'E' || 'ERASE' || 'DEL' || 'DELETE' => EraseCommand(c),
      'O' || 'OFFSET' => OffsetCommand(c),
      'TR' || 'TRIM' => TrimCommand(c),
      'EX' || 'EXTEND' => TrimCommand(c, extend: true),
      'F' || 'FILLET' => FilletCommand(c),
      'CHA' || 'CHAMFER' => ChamferCommand(c),
      'BR' || 'BREAK' => BreakCommand(c),
      'X' || 'EXPLODE' => ExplodeCommand(c),
      'AR' || 'ARRAY' || 'ARRAYRECT' => ArrayCommand(c),
      'ARRAYPOLAR' || 'AP' => PolarArrayCommand(c),
      'H' || 'BH' || 'HATCH' => HatchCommand(c),
      'S' || 'STRETCH' => StretchCommand(c),
      'MA' || 'MATCHPROP' => MatchPropCommand(c),
      'J' || 'JOIN' => JoinCommand(c),
      'DLI' || 'DIMLINEAR' => DimensionCommand(c),
      'DAL' || 'DIMALIGNED' => DimensionCommand(c, aligned: true),
      'DRA' || 'DIMRADIUS' => RadialDimensionCommand(c),
      'DDI' || 'DIMDIAMETER' => RadialDimensionCommand(c, diameter: true),
      'DAN' || 'DIMANGULAR' => AngularDimensionCommand(c),
      'DOR' || 'DIMORDINATE' => OrdinateDimensionCommand(c),
      'DCO' || 'DIMCONTINUE' => NextDimensionCommand(c),
      'DBA' || 'DIMBASELINE' => NextDimensionCommand(c, baseline: true),
      'LE' ||
      'LEAD' ||
      'LEADER' ||
      'QLEADER' ||
      'MLD' ||
      'MLEADER' => LeaderCommand(c),
      'LEN' || 'LENGTHEN' => LengthenCommand(c),
      'DIV' || 'DIVIDE' => DivideCommand(c),
      'ME' || 'MEASURE' => DivideCommand(c, measure: true),
      'PE' || 'PEDIT' => PeditCommand(c),
      'AL' || 'ALIGN' || '3AL' || '3DALIGN' => AlignCommand(c),
      'XL' || 'XLINE' => XlineCommand(c),
      'RAY' => XlineCommand(c, ray: true),
      'SPL' || 'SPLINE' => SplineCommand(c),
      'DO' || 'DONUT' => DonutCommand(c),
      'LI' || 'LS' || 'LIST' => ListCommand(c),
      'ID' => IdCommand(c),
      'CAL' => CalculateCommand(c),
      'REVC' || 'REVCLOUD' => CloudCommand(c),
      'OV' || 'OVERKILL' => OverkillCommand(c),
      'PU' || 'PURGE' || '-PURGE' => PurgeCommand(c),
      'EXT' || 'EXTRUDE' => ExtrudeCommand(c),
      'REV' || 'REVOLVE' => RevolveCommand(c),
      'SWEEP' => SweepCommand(c),
      'HELIX' => HelixCommand(c),
      'LOFT' => LoftCommand(c),
      'SMRULED' => RuledShellCommand(c),
      'PRESSPULL' || 'PULL' => PressPullCommand(c),
      'SHELL' || 'HOLLOW' => ShellCommand(c),
      'MATERIAL' || 'MATERIALS' || 'MAT' || 'RMAT' => MaterialCommand(c),
      '3DCLIP' || 'DVIEW' || 'SECTIONPLANE' => CutViewCommand(c),
      'LIGHT' || 'LIGHTS' || 'DISTANTLIGHT' => LightCommand(c),
      'UNI' || 'UNION' => CombineSolidsCommand(c, SolidKind.union),
      'SU' || 'SUBTRACT' => CombineSolidsCommand(c, SolidKind.subtraction),
      'IN' || 'INTERSECT' => CombineSolidsCommand(c, SolidKind.intersection),
      'VIEWBASE' => ModelViewCommand.base(c),
      'VIEWPROJ' => ModelViewCommand.beside(c),
      'VIEWSECTION' => SectionViewCommand(c),
      'VIEWDETAIL' => DetailViewCommand(c),
      'VIEWBREAK' => ViewBreakCommand(c),
      'VIEWEDIT' => ViewEditCommand(c),
      'VIEWUPDATE' => ViewUpdateCommand(c),
      'FSHOT' || 'FLATSHOT' => ModelViewCommand.flat(c),
      'SCANALIGN' => ScanAlignCommand(c),
      'SCANSLICE' => ScanSliceCommand(c),
      'SCANFIT' => ScanFitCommand(c),
      'SCANCOMPARE' => ScanCompareCommand(c),
      'AA' || 'AREA' => AreaCommand(c),
      'MV' || 'MVIEW' || '-VPORTS' => ViewportCommand(c),
      'VPORTS' => FourViewportsCommand(c),
      'VPALIGN' => AlignViewportCommand(c),
      'VPCLIP' => ViewportClipCommand(c),
      'VPSET' => ViewportSetCommand(c),
      'VPLAYER' => ViewportLayerCommand(c),
      'VPNAME' => ViewportSetCommand.name(c),
      'VPSCALE' => ViewportSetCommand.scale(c),
      'VPVIEW' => ViewportSetCommand.view(c),
      'SELECTSIMILAR' => SelectSimilarCommand(c),
      'ISOLATEOBJECTS' || 'ISOLATE' => HideCommand(c, isolate: true),
      'HIDEOBJECTS' => HideCommand(c),
      'UNISOLATEOBJECTS' || 'UNISOLATE' => ShowHiddenCommand(c),
      'LAYISO' => LayerIsolateCommand(c),
      'LAYUNISO' => LayerRestoreCommand(c),
      'LAYOFF' => PickedLayersCommand(c, 'LAYOFF'),
      'LAYFRZ' => PickedLayersCommand(c, 'LAYFRZ'),
      'LAYLCK' => PickedLayersCommand(c, 'LAYLCK'),
      'LAYCUR' => PickedLayersCommand(c, 'LAYCUR'),
      'LAYMCUR' => LayerOfObjectCommand(c, 'LAYMCUR'),
      'LAYULK' => LayerOfObjectCommand(c, 'LAYULK'),
      'LAYON' => AllLayersCommand(c, 'LAYON'),
      'LAYTHW' => AllLayersCommand(c, 'LAYTHW'),
      _ => null,
    };

/// Every command name and alias with a one-line English description, for
/// help and completion ([commandDescription] translates the description).
const commandHelp = <(String, String, String)>[
  ('LINE', 'L', 'Draw line segments'),
  ('PLINE', 'PL', 'Draw a polyline'),
  ('CIRCLE', 'C', 'Circle by center and radius'),
  ('ARC', 'A', 'Arc through three points'),
  ('RECTANG', 'REC', 'Rectangle by two corners'),
  ('ELLIPSE', 'EL', 'Ellipse by its axes'),
  ('POLYGON', 'POL', 'Regular polygon by center or edge'),
  ('TEXT', 'T', 'Single-line text'),
  ('MTEXT', 'MT', 'Text on several lines, wrapped in a box'),
  ('POINT', 'PO', 'Point'),
  ('SPLINE', 'SPL', 'Smooth curve through points'),
  ('XLINE', 'XL', 'Construction line without ends'),
  ('RAY', '', 'Line that starts at a point and never ends'),
  ('DONUT', 'DO', 'Filled ring or disc'),
  ('BLOCK', 'B', 'Make a block of objects, to insert again and again'),
  ('INSERT', 'I', 'Insert a block'),
  ('-XREF', '-XR', 'Reload, detach or bind an external reference'),
  ('BEDIT', 'BE', 'Change a block everywhere it is placed'),
  ('BCLOSE', 'BC', 'Leave the block being edited'),
  ('ATTSYNC', '', 'Give placed blocks the attributes their block has now'),
  ('REVCLOUD', 'REVC', 'Revision cloud round a change'),
  ('ATTDEF', 'ATT', 'Text each reference of a block has its own value for'),
  ('DIMLINEAR', 'DLI', 'Horizontal or vertical dimension'),
  ('DIMALIGNED', 'DAL', 'Dimension aligned to two points'),
  ('DIMRADIUS', 'DRA', 'Radius of a circle or arc'),
  ('DIMDIAMETER', 'DDI', 'Diameter of a circle or arc'),
  ('DIMANGULAR', 'DAN', 'Angle between lines, of an arc or at a vertex'),
  ('DIMORDINATE', 'DOR', 'X or Y coordinate of a point'),
  ('DIMCONTINUE', 'DCO', 'Dimensions in a row from the last one'),
  ('DIMBASELINE', 'DBA', 'Dimensions from the same start as the last one'),
  ('LEADER', 'LE', 'Arrow with a note'),
  ('HATCH', 'H', 'Fill an area or closed objects'),
  ('MVIEW', 'MV', 'Show the model on a layout, in a viewport'),
  ('VPORTS', '', 'Front, top, side and corner views of the model on a layout'),
  ('VPCLIP', '', 'Cut a viewport to another shape'),
  ('VPALIGN', '', 'Line up what a viewport shows with another'),
  ('VPSET', '', 'Name, scale, view and lock of a viewport'),
  ('VPLAYER', '', 'Hide or recolor layers in one viewport only'),
  ('STRETCH', 'S', 'Stretch the points inside a crossing window'),
  ('MATCHPROP', 'MA', 'Copy properties from one object to others'),
  ('PEDIT', 'PE', 'Edit a polyline: join, width, corners, curves'),
  ('JOIN', 'J', 'Join connected lines, arcs and polylines'),
  ('MOVE', 'M', 'Move objects'),
  ('COPY', 'CO', 'Copy objects'),
  ('COPYCLIP', '', 'Copy objects to the clipboard'),
  ('CUTCLIP', '', 'Move objects to the clipboard'),
  ('COPYBASE', '', 'Copy objects to the clipboard, held by a base point'),
  ('PASTECLIP', '', 'Paste what was copied, at the pointer'),
  ('PASTEORIG', 'PASTEORIGIN', 'Paste what was copied, where it was'),
  ('ROTATE', 'RO', 'Rotate objects'),
  ('SCALE', 'SC', 'Scale objects'),
  ('MIRROR', 'MI', 'Mirror objects'),
  ('3DMOVE', '3M', 'Move objects in any direction, up and down too'),
  ('3DROTATE', '3R', 'Rotate objects about an axis through a point'),
  ('ROTATE3D', '', 'Rotate objects about any line in space'),
  ('3DSCALE', '3S', 'Scale objects about a point in space'),
  ('MIRROR3D', '3DMIRROR', 'Mirror objects in any plane'),
  (
    '3DARRAY',
    '3A',
    'Copy objects in rows, columns and levels, or around an axis',
  ),
  ('OFFSET', 'O', 'Offset lines, circles, arcs and polylines'),
  ('TRIM', 'TR', 'Trim objects at their intersections'),
  ('EXTEND', 'EX', 'Extend lines, arcs and polylines to the nearest boundary'),
  (
    'FILLET',
    'F',
    'Round or square the corner between lines, arcs, circles or polyline segments',
  ),
  ('CHAMFER', 'CHA', 'Bevel the corner between two lines'),
  ('BREAK', 'BR', 'Remove part of an object, or split it'),
  ('LENGTHEN', 'LEN', 'Change the length of lines, arcs and polylines'),
  ('DIVIDE', 'DIV', 'Put points between equal parts of an object'),
  ('MEASURE', 'ME', 'Put points at equal distances along an object'),
  ('ALIGN', 'AL', 'Move and turn objects to line up with points'),
  ('EXPLODE', 'X', 'Break blocks and polylines into their parts'),
  ('ARRAY', 'AR', 'Copy objects in rows and columns'),
  ('ARRAYPOLAR', 'AP', 'Copy objects around a center'),
  ('ERASE', 'E', 'Erase objects'),
  ('UNDO', 'U', 'Undo the last change'),
  ('REDO', '', 'Redo'),
  ('ZOOM', 'Z', 'Zoom extents or window'),
  ('DIST', 'DI', 'Measure a distance'),
  ('AREA', 'AA', 'Measure an area and its perimeter'),
  ('OVERKILL', 'OV', 'Remove duplicate and overlapping objects'),
  ('PURGE', 'PU', 'Remove blocks, layers and styles that nothing uses'),
  ('VIEWBASE', '', 'Draw 3D parts from one side, then the sides next to it'),
  ('VIEWPROJ', '', 'Draw the sides next to a 2D view'),
  ('VIEWSECTION', '', 'Cut the parts along a line on a 2D view'),
  ('VIEWDETAIL', '', 'Draw a part of a 2D view at a larger scale'),
  ('VIEWBREAK', '', 'Leave out the middle of a long 2D view'),
  ('VIEWEDIT', '', 'Change the lines and the scale of 2D views'),
  ('VIEWUPDATE', '', 'Draw 2D views again after parts were changed'),
  ('FLATSHOT', 'FSHOT', 'Draw 3D parts as seen now, as plain lines'),
  ('EXTRUDE', 'EXT', 'Make a solid by raising an outline'),
  ('REVOLVE', 'REV', 'Make a solid by turning an outline about an axis'),
  ('SWEEP', '', 'Make a solid by taking an outline along a path'),
  ('HELIX', '', 'Draw a helix, to sweep a spring or a thread along'),
  ('LOFT', '', 'Make a solid between outlines above each other'),
  ('SMRULED', '', 'Bend a sheet between two outlines, as for a duct'),
  ('PRESSPULL', 'PULL', 'Pull a flat face of a solid out, or push it in'),
  ('SHELL', 'HOLLOW', 'Hollow a solid out, with some of its faces left open'),
  ('MATERIAL', 'MAT', 'Say what parts are made of, for their looks and weight'),
  ('3DCLIP', 'DVIEW', 'Cut the 3D view open with a plane, to look inside'),
  ('LIGHT', 'LIGHTS', 'Choose where the light in the 3D view comes from'),
  ('UNION', 'UNI', 'Join solids into one'),
  ('SUBTRACT', 'SU', 'Cut solids away from others'),
  ('INTERSECT', 'IN', 'Keep only what solids have in common'),
  ('SCANALIGN', '', 'Put a 3D scan level, square and at zero'),
  ('SCANSLICE', '', 'Cut a 3D scan into lines, arcs and circles'),
  ('SCANFIT', '', 'Fit an editable sheet metal part to a 3D scan of one'),
  ('SCANCOMPARE', '', 'Show in color how far a 3D scan is from the parts'),
  ('LIST', 'LI', 'Tell the layer, position and size of objects'),
  ('ID', '', 'Tell the coordinates of a point'),
  ('CAL', '', 'Work out a sum'),
  ('MSPACE', 'MS', 'Work on the model in a viewport of the layout'),
  ('PSPACE', 'PS', 'Go back from a viewport to the layout'),
  ('FIND', '', 'Find text in the drawing'),
  ('SELECTSIMILAR', '', 'Select objects like the ones picked'),
  ('ISOLATEOBJECTS', 'ISOLATE', 'Hide everything but the objects picked'),
  ('HIDEOBJECTS', '', 'Hide objects'),
  ('UNISOLATEOBJECTS', 'UNISOLATE', 'Show hidden objects'),
  ('LAYISO', '', 'Show only the layers of the objects picked'),
  ('LAYUNISO', '', 'Bring back the layers LAYISO hid or locked'),
  ('LAYOFF', '', 'Turn off the layers of the objects picked'),
  ('LAYON', '', 'Turn on all layers'),
  ('LAYFRZ', '', 'Freeze layer'),
  ('LAYTHW', '', 'Thaw all layers'),
  ('LAYLCK', '', 'Lock layer'),
  ('LAYULK', '', 'Unlock layer'),
  ('LAYMCUR', '', 'Make layer current'),
  ('LAYCUR', '', 'Move to current layer'),
];

// --- drawing ---

class LineCommand extends CadCommand {
  LineCommand(super.c);

  final _pts = <Offset>[];
  int _made = 0;

  @override
  bool get atHeight => true;

  @override
  String get name => 'LINE';

  @override
  String get prompt => _pts.isEmpty ? s.promptFirstPoint : s.promptNextPoint;

  @override
  List<String> get keywords => _made >= 2
      ? const ['Close', 'Undo']
      : (_made > 0 ? const ['Undo'] : const []);

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  void point(Offset p) {
    if (_pts.isNotEmpty) {
      c.addEntities([
        CadLine(c.newProps, start: _v(_pts.last), end: _v(p)),
      ], label: s.commandLine);
      _made++;
    }
    _pts.add(p);
  }

  @override
  bool keyword(String k) {
    if (k == 'C' && _made >= 2) {
      point(_pts.first);
      finish();
      return true;
    }
    if (k == 'U' && _made > 0) {
      // Undo inside the command keeps it running (controller.undo()
      // would cancel it).
      c.session.undo();
      _pts.removeLast();
      _made--;
      return true;
    }
    return false;
  }

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? const []
      : [CadLine(c.newProps, start: _v(_pts.last), end: _v(cursor))];
}

/// What PLINE is waiting for.
enum _PlineAsk {
  /// The next point, or the end of the arc.
  next,
  startWidth,
  endWidth,
  length,
  arcAngle,
  arcCenter,
  arcDirection,
  arcRadius,
  arcSecond,

  /// The chord of an arc whose centre is known.
  chordLength,

  /// Which way the chord goes, for an arc of known radius and angle.
  chordDirection,
}

/// PLINE: straight and arc segments, each with its own width. An arc
/// carries on in the direction of the segment before it, unless an option
/// says otherwise.
class PolylineCommand extends CadCommand {
  PolylineCommand(super.c) : _w0 = c.polylineWidth, _w1 = c.polylineWidth;

  final _pts = <Offset>[];

  /// The segment leaving each point but the last: bulge, start width and
  /// end width.
  final _segs = <(double, double, double)>[];

  /// Widths of the next segment.
  double _w0, _w1;

  bool _arcs = false;
  bool _half = false;
  var _ask = _PlineAsk.next;

  // What the options have settled about the next arc. Angles are in
  // radians, counter-clockwise.
  double? _angle, _direction, _radius;
  Offset? _center, _second;

  @override
  bool get atHeight => true;

  @override
  String get name => 'PLINE';

  bool get _arcStarted =>
      _angle != null ||
      _direction != null ||
      _radius != null ||
      _center != null ||
      _second != null;

  @override
  String get prompt {
    String width(double w) => c.formatLength(_half ? w / 2 : w);
    return switch (_ask) {
      _PlineAsk.next =>
        _pts.isEmpty
            ? s.promptStartPoint
            : _arcs
            ? s.promptArcEnd
            : s.promptNextPoint,
      _PlineAsk.startWidth =>
        _half
            ? s.promptHalfwidthStart(width(_w0))
            : s.promptWidthStart(width(_w0)),
      _PlineAsk.endWidth =>
        _half ? s.promptHalfwidthEnd(width(_w1)) : s.promptWidthEnd(width(_w1)),
      _PlineAsk.length => s.promptSegmentLength,
      _PlineAsk.arcAngle => s.promptArcAngle,
      _PlineAsk.arcCenter => s.promptCenterPoint,
      _PlineAsk.arcDirection => s.promptArcDirection,
      _PlineAsk.arcRadius => s.promptArcRadius,
      _PlineAsk.arcSecond => s.promptArcSecond,
      _PlineAsk.chordLength => s.promptChordLength,
      _PlineAsk.chordDirection => s.promptChordDirection,
    };
  }

  @override
  List<String> get keywords {
    if (_pts.isEmpty || _ask != _PlineAsk.next) return const [];
    if (_center != null) return const ['Angle', 'Length'];
    if (_radius != null) return const ['Angle'];
    if (_angle != null) return const ['Center', 'Radius'];
    if (_arcStarted) return const [];
    return [
      if (_arcs) ...['Angle', 'Center'] else 'Arc',
      if (_closing != null) 'Close',
      if (_arcs) 'Direction',
      'Halfwidth',
      if (_arcs) 'Line' else if (_segs.isNotEmpty) 'Length',
      if (_arcs) ...['Radius', 'Second'],
      if (_segs.isNotEmpty) 'Undo',
      'Width',
    ];
  }

  /// C closes, as it does while drawing lines; the arc's centre is CE.
  @override
  String keyFor(String name) => name == 'Center' ? 'CE' : super.keyFor(name);

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  /// Direction the last segment ends in; east when there is none.
  double get _heading {
    if (_segs.isEmpty) return 0;
    final d = _pts.last - _pts[_pts.length - 2];
    return d.direction + 2 * math.atan(_segs.last.$1);
  }

  /// Bulge of the arc from [a] to [b] that leaves [a] in [direction]. Null
  /// when [b] is straight behind.
  static double? _tangentBulge(Offset a, Offset b, double direction) {
    if (a == b) return null;
    final turn = _signed((b - a).direction - direction);
    if (math.pi - turn.abs() < 1e-9) return null;
    return turn.abs() < 1e-12 ? 0 : math.tan(turn / 2);
  }

  /// [a] between -pi and pi.
  static double _signed(double a) => math.atan2(math.sin(a), math.cos(a));

  /// Where the arc ends for the cursor or a pick at [p], and its bulge.
  /// Null when there is no such arc.
  (Offset, double)? _arcTo(Offset p) {
    final from = _pts.last;
    final center = _center, second = _second, radius = _radius, angle = _angle;
    if (center != null) {
      if (p == center) return null;
      final turn =
          ((p - center).direction - (from - center).direction) % (2 * math.pi);
      return _aroundCenter(turn);
    }
    if (p == from) return null;
    if (second != null) {
      // The angle at the second point is half of what the arc leaves of
      // the circle.
      final a = second - from, b = p - second;
      if (b == Offset.zero) return null;
      final turn = math.atan2(
        a.dx * b.dy - a.dy * b.dx,
        a.dx * b.dx + a.dy * b.dy,
      );
      if (math.pi - turn.abs() < 1e-9) return null;
      return (p, math.tan(turn / 2));
    }
    if (radius != null) {
      // The shorter arc, turning the way the polyline is already headed.
      final half = (p - from).distance / 2 / radius;
      if (half > 1 + 1e-9) return null;
      final b = math.tan(math.asin(math.min(half, 1)) / 2);
      final right =
          _segs.isNotEmpty && _signed((p - from).direction - _heading) < 0;
      return (p, right ? -b : b);
    }
    if (angle != null) return (p, math.tan(angle / 4));
    final b = _tangentBulge(from, p, _direction ?? _heading);
    return b == null ? null : (p, b);
  }

  /// The arc turning by [turn] around the centre.
  (Offset, double)? _aroundCenter(double turn) {
    if (turn.abs() < 1e-9 || 2 * math.pi - turn.abs() < 1e-9) return null;
    final d = _pts.last - _center!;
    final cos = math.cos(turn), sin = math.sin(turn);
    return (
      _center! + Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos),
      math.tan(turn / 4),
    );
  }

  /// The arc of known radius and angle with its chord along [direction].
  (Offset, double) _alongChord(double direction) => (
    _pts.last +
        Offset.fromDirection(
          direction,
          2 * _radius! * math.sin(_angle!.abs() / 2),
        ),
    math.tan(_angle! / 4),
  );

  /// The end and bulge of the segment to [p], or null when there is none.
  (Offset, double)? _segmentTo(Offset p) {
    final from = _pts.last;
    if (_ask == _PlineAsk.chordDirection) {
      return p == from ? null : _alongChord((p - from).direction);
    }
    if (_ask == _PlineAsk.length) {
      return p == from ? null : (_ahead((p - from).distance), 0);
    }
    if (_ask != _PlineAsk.next) return null;
    if (_arcs) return _arcTo(p);
    return p == from ? null : (p, 0);
  }

  Offset _ahead(double length) =>
      _pts.last + Offset.fromDirection(_heading, length);

  bool _add((Offset, double)? segment) {
    if (segment == null) return false;
    final (p, bulge) = segment;
    _pts.add(p);
    _segs.add((bulge, _w0, _w1));
    _w0 = _w1;
    _forgetArc();
    return true;
  }

  void _forgetArc() {
    _angle = _direction = _radius = null;
    _center = _second = null;
    _ask = _PlineAsk.next;
  }

  @override
  void point(Offset p) {
    if (_pts.isEmpty) {
      _pts.add(p);
      return;
    }
    final from = _pts.last;
    switch (_ask) {
      case _PlineAsk.next || _PlineAsk.length || _PlineAsk.chordDirection:
        _add(_segmentTo(p));
      case _PlineAsk.startWidth ||
          _PlineAsk.endWidth ||
          _PlineAsk.arcRadius ||
          _PlineAsk.chordLength:
        _answer((p - from).distance);
      case _PlineAsk.arcAngle:
        if (p != from) _setAngle(_signed((p - from).direction));
      case _PlineAsk.arcCenter:
        if (p == from) return;
        _center = p;
        _ask = _PlineAsk.next;
        if (_angle != null) _add(_aroundCenter(_angle!));
      case _PlineAsk.arcDirection:
        if (p == from) return;
        _direction = (p - from).direction;
        _ask = _PlineAsk.next;
      case _PlineAsk.arcSecond:
        if (p == from) return;
        _second = p;
        _ask = _PlineAsk.next;
    }
  }

  @override
  bool value(double v) {
    if (_pts.isEmpty) return super.value(v);
    return switch (_ask) {
      _PlineAsk.next ||
      _PlineAsk.arcCenter ||
      _PlineAsk.arcSecond => super.value(v),
      _PlineAsk.arcAngle => _setAngle(v * math.pi / 180),
      _PlineAsk.arcDirection => _setDirection(v * math.pi / 180),
      _PlineAsk.chordDirection => _add(_alongChord(v * math.pi / 180)),
      _ => _answer(v),
    };
  }

  bool _setDirection(double a) {
    _direction = a;
    _ask = _PlineAsk.next;
    return true;
  }

  bool _setAngle(double a) {
    if (a.abs() < 1e-9 || a.abs() > 2 * math.pi - 1e-9) return false;
    if (_center != null) return _add(_aroundCenter(a));
    _angle = a;
    _ask = _radius == null ? _PlineAsk.next : _PlineAsk.chordDirection;
    return true;
  }

  /// Takes a length, typed or picked.
  bool _answer(double v) {
    switch (_ask) {
      case _PlineAsk.startWidth:
        if (v < 0) return false;
        _w0 = _w1 = _half ? v * 2 : v;
        _ask = _PlineAsk.endWidth;
      case _PlineAsk.endWidth:
        if (v < 0) return false;
        _w1 = c.polylineWidth = _half ? v * 2 : v;
        _ask = _PlineAsk.next;
      case _PlineAsk.length:
        if (v <= 0) return false;
        return _add((_ahead(v), 0));
      case _PlineAsk.arcRadius:
        if (v <= 0) return false;
        _radius = v;
        _ask = _angle == null ? _PlineAsk.next : _PlineAsk.chordDirection;
      case _PlineAsk.chordLength:
        // A negative length takes the longer way round.
        final half = v.abs() / 2 / (_pts.last - _center!).distance;
        if (half == 0 || half > 1) return false;
        final turn = 2 * math.asin(half);
        return _add(_aroundCenter(v < 0 ? 2 * math.pi - turn : turn));
      default:
        return false;
    }
    return true;
  }

  /// Bulge of the segment that would close the polyline, or null when it
  /// can't be closed.
  double? get _closing {
    if (_segs.isEmpty) return null;
    if (_pts.last == _pts.first) return _segs.length > 1 ? 0 : null;
    if (_arcs) return _tangentBulge(_pts.last, _pts.first, _heading);
    return _segs.length > 1 || _segs.first.$1 != 0 ? 0 : null;
  }

  CadPolyline _make(
    List<Offset> pts,
    List<(double, double, double)> segs, {
    bool closed = false,
  }) {
    final end = segs.isEmpty ? 0.0 : segs.last.$3;
    final width = segs.every((g) => g.$2 == end && g.$3 == end) ? end : 0.0;
    return CadPolyline(
      c.newProps,
      vertices: [
        for (final (i, p) in pts.indexed)
          i < segs.length
              ? CadPolylineVertex(
                  p.dx,
                  p.dy,
                  bulge: segs[i].$1,
                  startWidth: segs[i].$2,
                  endWidth: segs[i].$3,
                )
              : CadPolylineVertex(p.dx, p.dy, startWidth: end, endWidth: end),
      ],
      constantWidth: width,
      closed: closed,
    );
  }

  @override
  void started() {
    if (_w0 > 0) c.note(s.notePolylineWidth(c.formatLength(_w0)));
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'C':
        final bulge = _closing!;
        // Already back at the start: that point is the closing one.
        if (_pts.last == _pts.first) {
          _pts.removeLast();
        } else {
          _segs.add((bulge, _w0, _w1));
        }
        c.addEntities([
          _make(_pts, _segs, closed: true),
        ], label: s.commandPolyline);
        finish();
      case 'U':
        _pts.removeLast();
        final undone = _segs.removeLast();
        _w0 = undone.$2;
        _w1 = undone.$3;
      case 'W' || 'H':
        _half = k == 'H';
        _ask = _PlineAsk.startWidth;
      case 'L' when _center != null:
        _ask = _PlineAsk.chordLength;
      case 'L' when _arcs:
        _arcs = false;
      case 'L':
        _ask = _PlineAsk.length;
      case 'A' when !_arcs:
        _arcs = true;
      case 'A':
        _ask = _PlineAsk.arcAngle;
      case 'CE':
        _ask = _PlineAsk.arcCenter;
      case 'D':
        _ask = _PlineAsk.arcDirection;
      case 'R':
        _ask = _PlineAsk.arcRadius;
      case 'S':
        _ask = _PlineAsk.arcSecond;
    }
    return true;
  }

  /// Accepts the width offered, leaves an unfinished option, or finishes.
  @override
  void enter() {
    if (_ask == _PlineAsk.startWidth) {
      _answer(_half ? _w0 / 2 : _w0);
    } else if (_ask == _PlineAsk.endWidth) {
      _answer(_half ? _w1 / 2 : _w1);
    } else if (_ask != _PlineAsk.next || _arcStarted) {
      _forgetArc();
    } else {
      if (_segs.isNotEmpty) {
        c.addEntities([_make(_pts, _segs)], label: s.commandPolyline);
      }
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_pts.isEmpty) return const [];
    final next = _segmentTo(cursor);
    return [
      if (next != null)
        _make([..._pts, next.$1], [..._segs, (next.$2, _w0, _w1)])
      else if (_segs.isNotEmpty)
        _make(_pts, _segs),
      // What an option asks for is measured from the last point.
      if (_ask != _PlineAsk.next || (next == null && cursor != _pts.last))
        CadLine(c.newProps, start: _v(_pts.last), end: _v(cursor)),
    ];
  }
}

enum _CircleBy { center, twoPoints, threePoints, twoTangents, threeTangents }

/// CIRCLE by centre and radius or diameter, by the two ends of a
/// diameter, or through three points.
class CircleCommand extends CadCommand {
  CircleCommand(super.c);

  var _by = _CircleBy.center;
  bool _diameter = false;

  /// The centre, or the points on the circle so far.
  final _pts = <Offset>[];

  /// What the circle has to touch, and where each was picked.
  final _tangents = <CadTangent>[];

  bool get _touches =>
      _by == _CircleBy.twoTangents || _by == _CircleBy.threeTangents;

  /// Both objects are picked and the radius is wanted.
  bool get _asksRadius => _by == _CircleBy.twoTangents && _tangents.length == 2;

  bool get _hasCenter => _by == _CircleBy.center && _pts.isNotEmpty;

  @override
  bool get atHeight => true;

  @override
  String get name => 'CIRCLE';

  @override
  String get prompt => switch (_by) {
    _CircleBy.center =>
      _pts.isEmpty
          ? s.promptCenterPoint
          : _diameter
          ? s.promptDiameter
          : switch (c.circleRadius) {
              final r? => s.promptTangentRadius(c.formatLength(r)),
              null => s.promptRadius,
            },
    _CircleBy.twoPoints =>
      _pts.isEmpty ? s.promptDiameterFirst : s.promptDiameterSecond,
    _CircleBy.threePoints => switch (_pts.length) {
      0 => s.promptCircleFirst,
      1 => s.promptCircleSecond,
      _ => s.promptCircleThird,
    },
    _ when _asksRadius => s.promptTangentRadius(c.formatLength(_tangentRadius)),
    _ => switch (_tangents.length) {
      0 => s.promptTangentFirst,
      1 => s.promptTangentSecond,
      _ => s.promptTangentThird,
    },
  };

  @override
  List<String> get keywords => _by != _CircleBy.center
      ? const []
      : _pts.isEmpty
      ? const ['3P', '2P', 'Ttr', '3T']
      : _diameter
      ? const []
      : const ['Diameter'];

  /// A digit alone is a number, not an option.
  @override
  String keyFor(String name) =>
      name.startsWith(RegExp(r'\d')) ? name : super.keyFor(name);

  @override
  bool get picksObjects => _touches && !_asksRadius;

  /// The last radius, or else one that suits where the objects were picked.
  double get _tangentRadius {
    final [(_, a), (_, b)] = _tangents;
    return c.circleRadius ??
        math.max((Offset(a.$1, a.$2) - Offset(b.$1, b.$2)).distance / 2, 1e-6);
  }

  /// The line, arc or circle at [p] and the point itself.
  CadTangent? _tangentAt(Offset p) {
    final e = c.entityAt(p);
    if (e == null || e is CadPolyline && e.is3d) return null;
    final at = (p.dx, p.dy);
    final curve = curveAt(e, at);
    return curve == null ? null : (curve, at);
  }

  void _pickTangent(Offset p) {
    final t = _tangentAt(p);
    if (t == null) {
      if (c.entityAt(p) != null) c.note(s.noteTangentUnsupported);
      return;
    }
    if (_tangents.length < 2) {
      _tangents.add(t);
      return;
    }
    _makeTangent(circleTangentToThree(_tangents[0], _tangents[1], t));
  }

  void _makeTangent(({double x, double y, double r})? circle) => circle == null
      ? c.note(s.noteNoTangentCircle)
      : _make((Offset(circle.x, circle.y), circle.r));

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case '2P':
        _by = _CircleBy.twoPoints;
      case '3P':
        _by = _CircleBy.threePoints;
      case 'T':
        _by = _CircleBy.twoTangents;
      case '3T':
        _by = _CircleBy.threeTangents;
      default:
        _diameter = true;
    }
    return true;
  }

  @override
  Offset? get base => _pts.lastOrNull;

  /// The circle with [p] as the last point, or null when there is none.
  (Offset, double)? _circle(Offset p) {
    if (_pts.isEmpty) return null;
    final a = _pts.first, d = (p - a).distance;
    final circle = switch (_by) {
      _CircleBy.center => (a, _diameter ? d / 2 : d),
      _CircleBy.twoPoints => ((a + p) / 2, d / 2),
      _CircleBy.threePoints =>
        _pts.length < 2 ? null : circleThrough(a, _pts[1], p),
      _CircleBy.twoTangents || _CircleBy.threeTangents => null,
    };
    return circle == null || circle.$2 <= 0 ? null : circle;
  }

  @override
  void point(Offset p) {
    if (_touches) {
      if (picksObjects) _pickTangent(p);
      return;
    }
    if (_pts.isEmpty || (_by == _CircleBy.threePoints && _pts.length < 2)) {
      if (p != _pts.lastOrNull) _pts.add(p);
      return;
    }
    _make(_circle(p));
  }

  void _make((Offset, double)? circle) {
    if (circle == null) return;
    final (center, radius) = circle;
    c.addEntities([
      CadCircle(c.newProps, center: _v(center), radius: radius),
    ], label: s.commandCircle);
    c.circleRadius = radius;
    finish();
  }

  @override
  void enter() {
    if (_asksRadius) {
      value(_tangentRadius);
    } else if (_hasCenter && !_diameter && c.circleRadius != null) {
      value(c.circleRadius!);
    } else {
      super.enter();
    }
  }

  @override
  bool value(double v) {
    if (_touches) {
      if (!_asksRadius || v <= 0) return false;
      _makeTangent(circleTangentTo(_tangents[0], _tangents[1], v));
      return true;
    }
    if (!_hasCenter) return super.value(v);
    if (v > 0) _make((_pts.first, _diameter ? v / 2 : v));
    return true;
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_by == _CircleBy.threeTangents && _tangents.length == 2) {
      final third = _tangentAt(cursor);
      final made = third == null
          ? null
          : circleTangentToThree(_tangents[0], _tangents[1], third);
      return [
        if (made != null)
          CadCircle(
            c.newProps,
            center: CadVec3(made.x, made.y),
            radius: made.r,
          ),
      ];
    }
    final from = base;
    if (from == null) return const [];
    final circle = _circle(cursor);
    return [
      if (circle != null)
        CadCircle(c.newProps, center: _v(circle.$1), radius: circle.$2),
      CadLine(c.newProps, start: _v(from), end: _v(cursor)),
    ];
  }

  @override
  String? readout(Offset cursor) {
    if (_pts.isEmpty) return null;
    if (_diameter || _by == _CircleBy.twoPoints) {
      return 'Ø ${c.formatLength((cursor - _pts.first).distance)}';
    }
    if (_hasCenter) {
      return 'R ${c.formatLength((cursor - _pts.first).distance)}';
    }
    final circle = _circle(cursor);
    return circle == null
        ? super.readout(cursor)
        : 'R ${c.formatLength(circle.$2)}';
  }
}

/// The circle through three points, or null when they're collinear.
(Offset, double)? circleThrough(Offset a, Offset b, Offset p) {
  final d =
      2 * (a.dx * (b.dy - p.dy) + b.dx * (p.dy - a.dy) + p.dx * (a.dy - b.dy));
  if (d.abs() < 1e-12) return null;
  final a2 = a.dx * a.dx + a.dy * a.dy;
  final b2 = b.dx * b.dx + b.dy * b.dy;
  final p2 = p.dx * p.dx + p.dy * p.dy;
  final ux = (a2 * (b.dy - p.dy) + b2 * (p.dy - a.dy) + p2 * (a.dy - b.dy)) / d;
  final uy = (a2 * (p.dx - b.dx) + b2 * (a.dx - p.dx) + p2 * (b.dx - a.dx)) / d;
  final cen = Offset(ux, uy);
  return (cen, (a - cen).distance);
}

/// An arc from [a] through [b] to [p].
CadArc? arcThrough(CadEntityProps props, Offset a, Offset b, Offset p) {
  final circle = circleThrough(a, b, p);
  if (circle == null) return null;
  final (cen, r) = circle;
  double ang(Offset q) => math.atan2(q.dy - cen.dy, q.dx - cen.dx);
  final a0 = ang(a), a1 = ang(b), a2 = ang(p);
  // Counter-clockwise from a to p passes through b?
  double ccw(double from, double to) {
    final d = (to - from) % (2 * math.pi);
    return d < 0 ? d + 2 * math.pi : d;
  }

  final through = ccw(a0, a1) < ccw(a0, a2);
  return CadArc(
    props,
    center: _v(cen),
    radius: r,
    startAngle: through ? a0 : a2,
    endAngle: through ? a2 : a0,
  );
}

class ArcCommand extends CadCommand {
  ArcCommand(super.c);

  final _pts = <Offset>[];

  @override
  bool get atHeight => true;

  @override
  String get name => 'ARC';

  @override
  String get prompt => switch (_pts.length) {
    0 => s.promptArcStart,
    1 => s.promptArcSecond,
    _ => s.promptArcEnd,
  };

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  void point(Offset p) {
    if (_pts.length < 2) {
      _pts.add(p);
      return;
    }
    final arc = arcThrough(c.newProps, _pts[0], _pts[1], p);
    if (arc == null) return;
    c.addEntities([arc], label: s.commandArc);
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_pts.length == 1) {
      return [CadLine(c.newProps, start: _v(_pts[0]), end: _v(cursor))];
    }
    if (_pts.length == 2) {
      final arc = arcThrough(c.newProps, _pts[0], _pts[1], cursor);
      return arc == null ? const [] : [arc];
    }
    return const [];
  }
}

CadPolyline _rectangle(CadEntityProps props, Offset a, Offset b) => CadPolyline(
  props,
  vertices: [
    CadPolylineVertex(a.dx, a.dy),
    CadPolylineVertex(b.dx, a.dy),
    CadPolylineVertex(b.dx, b.dy),
    CadPolylineVertex(a.dx, b.dy),
  ],
  closed: true,
);

/// Width and height of the box from [a] to [cursor].
String? _boxReadout(CadViewController c, Offset? a, Offset cursor) => a == null
    ? null
    : '${c.formatLength((cursor.dx - a.dx).abs())} × '
          '${c.formatLength((cursor.dy - a.dy).abs())}';

/// What RECTANG is waiting for.
enum _RectAsk {
  corner,
  fillet,
  chamferFirst,
  chamferSecond,
  lineWidth,
  other,
  rotation,
  area,
  areaWidth,
  width,
  height,

  /// Which of the four ways a rectangle of known size goes.
  side,
}

class RectangleCommand extends CadCommand {
  RectangleCommand(super.c);

  var _ask = _RectAsk.corner;
  Offset? _a;

  /// Counter-clockwise from the x axis, in radians.
  double _rotation = 0;
  double _area = 0, _width = 0, _height = 0;

  @override
  bool get atHeight => true;

  @override
  String get name => 'RECTANG';

  @override
  String get prompt => switch (_ask) {
    _RectAsk.corner => s.promptFirstCorner,
    _RectAsk.fillet => s.promptFilletRadius(
      c.formatLength(c.rectangleCorners.fillet),
    ),
    _RectAsk.chamferFirst => s.promptChamferDistance1(
      c.formatLength(c.rectangleCorners.chamfer.$1),
    ),
    _RectAsk.chamferSecond => s.promptChamferDistance2(
      c.formatLength(c.rectangleCorners.chamfer.$2),
    ),
    _RectAsk.lineWidth => s.promptLineWidth(
      c.formatLength(c.rectangleLineWidth),
    ),
    _RectAsk.other => s.promptOtherCorner,
    _RectAsk.rotation => s.promptRotationAngle,
    _RectAsk.area => s.promptRectArea,
    _RectAsk.areaWidth || _RectAsk.width => s.promptRectWidth,
    _RectAsk.height => s.promptRectHeight,
    _RectAsk.side => s.promptRectSide,
  };

  @override
  List<String> get keywords => switch (_ask) {
    _RectAsk.corner => const ['Chamfer', 'Fillet', 'Width'],
    _RectAsk.other => const ['Area', 'Dimensions', 'Rotate'],
    _ => const [],
  };

  @override
  Offset? get base => switch (_ask) {
    _RectAsk.other || _RectAsk.rotation || _RectAsk.side => _a,
    _ => null,
  };

  @override
  void started() {
    // The corners and width set last time are used again, so say so.
    final (:fillet, :chamfer) = c.rectangleCorners;
    final set = [
      if (fillet > 0) '${s.commandFillet} ${c.formatLength(fillet)}',
      if (chamfer.$1 > 0 || chamfer.$2 > 0)
        '${s.commandChamfer} ${c.formatLength(chamfer.$1)}, '
            '${c.formatLength(chamfer.$2)}',
      if (c.rectangleLineWidth > 0)
        '${s.keywordWidth} ${c.formatLength(c.rectangleLineWidth)}',
    ];
    if (set.isNotEmpty) c.note(set.join('  '));
  }

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    _ask = switch (k) {
      'C' => _RectAsk.chamferFirst,
      'F' => _RectAsk.fillet,
      'W' => _RectAsk.lineWidth,
      'A' => _RectAsk.area,
      'D' => _RectAsk.width,
      _ => _RectAsk.rotation,
    };
    return true;
  }

  /// [p] from the first corner, along the sides of the rectangle.
  Offset _local(Offset p) => _turned(p - _a!, -_rotation);

  static Offset _turned(Offset d, double angle) {
    final cos = math.cos(angle), sin = math.sin(angle);
    return Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos);
  }

  /// Whether the corners that are set fit a rectangle of this size;
  /// otherwise they stay sharp, as in AutoCAD.
  bool _cornersFit(double width, double height) {
    final (:fillet, :chamfer) = c.rectangleCorners;
    final need = fillet > 0 ? 2 * fillet : chamfer.$1 + chamfer.$2;
    return need > 0 && need <= math.min(width.abs(), height.abs()) + 1e-9;
  }

  /// The rectangle that reaches [d] along its sides; null when it is flat.
  CadPolyline? _make(Offset d) {
    if (d.dx.abs() < 1e-12 || d.dy.abs() < 1e-12) return null;
    final corners = [
      Offset.zero,
      Offset(d.dx, 0),
      d,
      Offset(0, d.dy),
    ].map((o) => _a! + _turned(o, _rotation));
    final sharp = CadPolyline(
      c.newProps,
      vertices: [for (final o in corners) CadPolylineVertex(o.dx, o.dy)],
      closed: true,
      constantWidth: c.rectangleLineWidth,
    );
    if (!_cornersFit(d.dx, d.dy)) return sharp;
    final (:fillet, :chamfer) = c.rectangleCorners;
    final made = fillet > 0
        ? filletPolyline(sharp, fillet)
        : chamferPolyline(sharp, chamfer.$1, chamfer.$2);
    return made!.polyline;
  }

  /// Where a rectangle of known size reaches when it goes towards [p].
  Offset _towards(Offset p) {
    final d = _local(p);
    return Offset(d.dx < 0 ? -_width : _width, d.dy < 0 ? -_height : _height);
  }

  void _add(CadPolyline? made) {
    if (made == null) return;
    c.addEntities([made], label: s.commandRectangle);
    finish();
  }

  @override
  void point(Offset p) {
    switch (_ask) {
      case _RectAsk.corner:
        _a = p;
        _ask = _RectAsk.other;
      case _RectAsk.other:
        _add(_make(_local(p)));
      case _RectAsk.rotation when p != _a:
        final d = p - _a!;
        _rotation = math.atan2(d.dy, d.dx);
        _ask = _RectAsk.other;
      case _RectAsk.side:
        _add(_make(_towards(p)));
      default:
    }
  }

  /// The height that makes [_area] with [_width], less what the corners
  /// take away.
  double _heightForArea() {
    final (:fillet, :chamfer) = c.rectangleCorners;
    final lost = fillet > 0
        ? (4 - math.pi) * fillet * fillet
        : 2 * chamfer.$1 * chamfer.$2;
    final height = (_area + lost) / _width;
    return _cornersFit(_width, height) ? height : _area / _width;
  }

  @override
  bool value(double v) {
    switch (_ask) {
      case _RectAsk.corner:
        return super.value(v);
      case _RectAsk.other || _RectAsk.side:
        return false;
      case _RectAsk.rotation:
        _rotation = v * math.pi / 180;
        _ask = _RectAsk.other;
        return true;
      case _RectAsk.fillet ||
              _RectAsk.chamferFirst ||
              _RectAsk.chamferSecond ||
              _RectAsk.lineWidth
          when v < 0:
        return false;
      case _RectAsk.fillet:
        c.rectangleCorners = (fillet: v, chamfer: (0, 0));
        _ask = _RectAsk.corner;
      case _RectAsk.chamferFirst:
        // The second distance defaults to the first.
        c.rectangleCorners = (fillet: 0, chamfer: (v, v));
        _ask = _RectAsk.chamferSecond;
      case _RectAsk.chamferSecond:
        final first = c.rectangleCorners.chamfer.$1;
        c.rectangleCorners = (fillet: 0, chamfer: (first, v));
        _ask = _RectAsk.corner;
      case _RectAsk.lineWidth:
        c.rectangleLineWidth = v;
        _ask = _RectAsk.corner;
      case _ when v <= 0:
        return false;
      case _RectAsk.area:
        _area = v;
        _ask = _RectAsk.areaWidth;
      case _RectAsk.areaWidth:
        _width = v;
        _height = _heightForArea();
        _ask = _RectAsk.side;
      case _RectAsk.width:
        _width = v;
        _ask = _RectAsk.height;
      case _RectAsk.height:
        _height = v;
        _ask = _RectAsk.side;
    }
    return true;
  }

  @override
  void enter() {
    switch (_ask) {
      case _RectAsk.corner || _RectAsk.other:
        finish();
      case _RectAsk.chamferFirst:
        _ask = _RectAsk.chamferSecond;
      case _RectAsk.fillet || _RectAsk.chamferSecond || _RectAsk.lineWidth:
        _ask = _RectAsk.corner;
      case _RectAsk.side:
        _add(_make(Offset(_width, _height)));
      default:
        _ask = _RectAsk.other;
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) => switch (_ask) {
    _RectAsk.other => [?_make(_local(cursor))],
    _RectAsk.side => [?_make(_towards(cursor))],
    _RectAsk.rotation => [CadLine(c.newProps, start: _v(_a!), end: _v(cursor))],
    _ => const [],
  };

  @override
  String? readout(Offset cursor) => switch (_ask) {
    _RectAsk.other => _boxReadout(c, Offset.zero, _local(cursor)),
    _RectAsk.side => _boxReadout(c, Offset.zero, Offset(_width, _height)),
    _ => super.readout(cursor),
  };
}

/// ELLIPSE by the ends of one axis, or its centre and one end, and the
/// distance from the centre to the other axis.
class EllipseCommand extends CadCommand {
  EllipseCommand(super.c);

  bool _byCenter = false;
  Offset? _first, _center, _axisEnd;

  @override
  bool get atHeight => true;

  @override
  String get name => 'ELLIPSE';

  @override
  String get prompt => _axisEnd != null
      ? s.promptEllipseOther
      : _first == null
      ? (_byCenter ? s.promptEllipseCenter : s.promptEllipseAxisStart)
      : (_byCenter ? s.promptEllipseAxisStart : s.promptEllipseAxisEnd);

  @override
  List<String> get keywords =>
      _first == null && !_byCenter ? const ['Center'] : const [];

  @override
  Offset? get base => _center ?? _first;

  @override
  bool keyword(String k) {
    if (k != 'C' || _first != null) return false;
    return _byCenter = true;
  }

  @override
  void point(Offset p) {
    final first = _first;
    if (first == null) {
      _first = p;
    } else if (_axisEnd == null) {
      if (p == first) return;
      _center = _byCenter ? first : (first + p) / 2;
      _axisEnd = p;
    } else {
      _make((p - _center!).distance);
    }
  }

  @override
  bool value(double v) {
    if (_axisEnd == null) return super.value(v);
    if (v <= 0) return false;
    _make(v);
    return true;
  }

  CadEllipse? _ellipse(double other) =>
      ellipseFrom(c.newProps, _v(_center!), _v(_axisEnd!), other);

  void _make(double other) {
    final e = _ellipse(other);
    if (e == null) return;
    c.addEntities([e], label: s.entityEllipse);
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final from = base;
    if (from == null) return const [];
    return [
      if (_axisEnd != null) ?_ellipse((cursor - from).distance),
      CadLine(c.newProps, start: _v(from), end: _v(cursor)),
    ];
  }
}

/// POLYGON: a number of sides, then a centre and radius (inside or
/// around the circle) or one edge.
class PolygonCommand extends CadCommand {
  PolygonCommand(super.c);

  static const maxSides = 1024;

  int? _sides;
  bool _byEdge = false;
  bool? _circumscribed;
  Offset? _at;

  @override
  bool get atHeight => true;

  @override
  String get name => 'POLYGON';

  @override
  String get prompt => _sides == null
      ? s.promptPolygonSides('${c.polygonSides}')
      : _byEdge
      ? (_at == null ? s.promptPolygonEdgeStart : s.promptPolygonEdgeEnd)
      : _at == null
      ? s.promptPolygonCenter
      : _circumscribed == null
      ? s.promptPolygonFit
      : s.promptRadius;

  @override
  List<String> get keywords => _sides == null || _byEdge
      ? const []
      : _at == null
      ? const ['Edge']
      : _circumscribed == null
      ? const ['Inscribed', 'Circumscribed']
      : const [];

  bool get _wantsRadius => !_byEdge && _circumscribed != null;

  @override
  Offset? get base => _byEdge || _wantsRadius ? _at : null;

  @override
  bool keyword(String k) {
    if (_sides == null || _byEdge) return false;
    if (_at == null) {
      if (k != 'E') return false;
      return _byEdge = true;
    }
    if (_circumscribed != null || (k != 'I' && k != 'C')) return false;
    _circumscribed = k == 'C';
    return true;
  }

  @override
  bool value(double v) {
    if (_sides == null) {
      final n = v.round();
      if (n < 3 || n > maxSides) return false;
      _sides = c.polygonSides = n;
      return true;
    }
    if (!_wantsRadius) return super.value(v);
    if (v <= 0) return false;
    // A typed radius stands the polygon on a level side.
    final a = -math.pi / 2 + (_circumscribed! ? 0 : math.pi / _sides!);
    point(_at! + Offset(math.cos(a), math.sin(a)) * v);
    return true;
  }

  @override
  void enter() {
    if (_sides == null) {
      _sides = c.polygonSides;
    } else if (!_byEdge && _at != null && _circumscribed == null) {
      _circumscribed = false;
    } else {
      finish();
    }
  }

  CadPolyline? _polygon(Offset p) {
    final at = _at!;
    if (p == at) return null;
    return _byEdge
        ? polygonOnEdge(c.newProps, _sides!, at.dx, at.dy, p.dx, p.dy)
        : polygonAround(
            c.newProps,
            _sides!,
            at.dx,
            at.dy,
            p.dx,
            p.dy,
            circumscribed: _circumscribed!,
          );
  }

  @override
  void point(Offset p) {
    if (_sides == null) return;
    if (_at == null) {
      _at = p;
    } else if (_byEdge || _wantsRadius) {
      final made = _polygon(p);
      if (made == null) return;
      c.addEntities([made], label: s.commandPolygon);
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      base == null ? const [] : [?_polygon(cursor)];
}

class PointCommand extends CadCommand {
  PointCommand(super.c);

  @override
  bool get atHeight => true;

  @override
  String get name => 'POINT';

  @override
  String get prompt => s.promptPoint;

  @override
  void point(Offset p) => c.addEntities([
    CadPoint(c.newProps, position: _v(p)),
  ], label: s.commandPoint);
}

class TextCommand extends CadCommand {
  TextCommand(super.c);

  Offset? _at;
  double? _height;
  double? _rotation;
  bool _askStyle = false;

  @override
  bool get atHeight => true;

  @override
  String get name => 'TEXT';

  @override
  String get prompt => _askStyle
      ? s.promptTextStyle(c.textStyle.name)
      : _at == null
      ? s.promptTextStart
      : _height == null
      ? s.promptTextHeight(c.formatLength(c.textHeight))
      : _rotation == null
      ? s.promptTextRotation
      : s.promptEnterText;

  @override
  List<String> get keywords =>
      _at == null && !_askStyle ? const ['Style'] : const [];

  @override
  bool keyword(String k) =>
      k == 'S' && keywords.isNotEmpty && (_askStyle = true);

  @override
  Offset? get base => _at != null && _rotation == null ? _at : null;

  @override
  bool get acceptsText => _askStyle || _rotation != null;

  @override
  void point(Offset p) {
    if (_askStyle) return;
    final at = _at;
    if (at == null) {
      _at = p;
      // A style can fix the height, and then it isn't asked for.
      final own = c.textStyle.height;
      if (own > 0) _height = own;
    } else if (_height == null) {
      final h = (p - at).distance;
      if (h > 0) _height = c.textHeight = h;
    } else {
      _rotation ??= math.atan2(p.dy - at.dy, p.dx - at.dx);
    }
  }

  @override
  bool value(double v) {
    if (_at == null) return false;
    if (_height == null) {
      if (v <= 0) return false;
      _height = c.textHeight = v;
      return true;
    }
    if (_rotation == null) {
      _rotation = v * math.pi / 180;
      return true;
    }
    return false;
  }

  @override
  void text(String t) {
    if (_askStyle) {
      _askStyle = !_chooseStyle(c, t);
      return;
    }
    if (t.isEmpty) {
      finish();
      return;
    }
    c.addEntities([
      CadText(
        c.newProps,
        text: t,
        position: _v(_at!),
        height: _height!,
        rotation: _rotation!,
        widthFactor: c.textStyle.widthFactor,
        oblique: c.textStyle.oblique,
        style: c.textStyle.name,
      ),
    ], label: s.commandText);
    // Like DTEXT: the next line goes below.
    final down = Offset(
      math.sin(_rotation!) * _height! * 1.67,
      -math.cos(_rotation!) * _height! * 1.67,
    );
    _at = _at! + down;
  }

  @override
  void enter() {
    if (_askStyle) {
      _askStyle = false;
      return;
    }
    if (_at != null && _height == null) {
      _height = c.textHeight;
    } else if (_height != null && _rotation == null) {
      _rotation = 0;
    } else {
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final at = _at;
    if (at == null) return const [];
    return [
      CadText(
        c.newProps,
        text: s.commandText,
        position: _v(at),
        height: _height ?? c.textHeight,
        rotation: _rotation ?? 0,
        widthFactor: c.textStyle.widthFactor,
        oblique: c.textStyle.oblique,
        style: c.textStyle.name,
      ),
    ];
  }
}

/// Makes the text style called [name] the one for new text. Says so and
/// returns false when there is none.
bool _chooseStyle(CadViewController c, String name) {
  final trimmed = name.trim();
  final style = textStyleNamed(c.drawing, trimmed);
  if (style == null && trimmed.isNotEmpty) {
    c.note(c.strings.noteNoTextStyle(trimmed));
    return false;
  }
  if (style != null) c.useTextStyle(style.name);
  return true;
}

/// MTEXT: a box for the text to wrap in, then its lines. Enter on an
/// empty line places it.
/// ATTDEF: what an attribute is called and asks for, then where it goes,
/// as for TEXT.
class AttributeDefinitionCommand extends TextCommand {
  AttributeDefinitionCommand(super.c);

  String? _tag, _question, _default;

  bool get _described => _default != null;

  @override
  String get name => 'ATTDEF';

  @override
  String get prompt => _tag == null
      ? s.promptAttributeTag
      : _question == null
      ? s.promptAttributeQuestion
      : _default == null
      ? s.promptAttributeDefault
      : super.prompt;

  @override
  bool get acceptsText => !_described || _askStyle;

  @override
  List<String> get keywords => _described ? super.keywords : const [];

  @override
  void text(String t) {
    if (_tag == null) {
      // Tags have no spaces, as commands that list them split there.
      final tag = t.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');
      tag.isEmpty ? finish() : _tag = tag;
    } else if (_question == null) {
      _question = t.trim();
    } else if (_default == null) {
      _default = t;
    } else {
      super.text(t);
    }
  }

  @override
  void point(Offset p) {
    if (!_described) return;
    super.point(p);
    _place();
  }

  @override
  bool value(double v) {
    final taken = super.value(v);
    _place();
    return taken;
  }

  @override
  void enter() {
    super.enter();
    _place();
  }

  CadAttributeDefinition _definition(Offset at) => CadAttributeDefinition(
    c.newProps,
    tag: _tag!,
    prompt: _question!,
    text: _default!,
    position: _v(at),
    height: _height ?? c.textHeight,
    rotation: _rotation ?? 0,
    widthFactor: c.textStyle.widthFactor,
    oblique: c.textStyle.oblique,
    style: c.textStyle.name,
  );

  void _place() {
    if (_rotation == null) return;
    c.addEntities([_definition(_at!)], label: s.commandAttribute);
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      _described ? [_definition(_at ?? cursor)] : const [];
}

/// BLOCK: makes a block of the selection, which a reference of it replaces.
class BlockCommand extends _SelectionCommand {
  BlockCommand(super.c);

  String? _blockName;

  /// A block has the name that was typed, and it isn't settled whether to
  /// replace it.
  bool _asking = false;

  @override
  String get name => 'BLOCK';

  @override
  String get selectedPrompt => _blockName == null
      ? s.promptBlockName
      : _asking
      ? s.promptRedefineBlock(_blockName!)
      : s.promptBasePoint;

  @override
  bool get acceptsText => !selecting && _blockName == null;

  @override
  List<String> get keywords => _asking ? const ['Yes', 'No'] : const [];

  @override
  void text(String t) {
    if (t.trim().isEmpty) return finish();
    final name = blockNameOf(t);
    if (name == null) return c.note(s.noteBlockName);
    final old = c.drawing.block(name);
    if (showsBlock(c.drawing, c.selection, name) ||
        c.space == CadBlockSpace(name)) {
      return c.note(s.noteBlockInItself(name));
    }
    // What another file or a sheet shows isn't this drawing's to replace.
    if (old != null && !insertableBlocks(c.drawing).contains(old)) {
      return c.note(s.noteBlockName);
    }
    _blockName = old?.name ?? name;
    _asking = old != null;
  }

  @override
  bool keyword(String k) {
    if (!_asking || (k != 'Y' && k != 'N')) return false;
    _asking = false;
    if (k == 'N') _blockName = null;
    return true;
  }

  @override
  void enter() {
    if (_asking) {
      keyword('N');
    } else {
      super.enter();
    }
  }

  @override
  void point(Offset p) {
    if (_blockName == null || _asking) return;
    c.makeBlock(_blockName!, _v(p));
    finish();
  }
}

/// A command that starts with the name of a block.
abstract class _NamedBlockCommand extends CadCommand {
  _NamedBlockCommand(super.c);

  late final List<CadBlock> _blocks = choices();
  CadBlock? _block;

  /// The blocks it can be used on.
  List<CadBlock> choices() => insertableBlocks(c.drawing);

  String get namePrompt;

  /// Called when [_block] is known.
  void chosen() {}

  /// The block Enter takes.
  CadBlock? get _last {
    final last = c.lastInserted?.toUpperCase();
    return _blocks.where((b) => b.name.toUpperCase() == last).firstOrNull;
  }

  static String _withDefault(String prompt, String? value) =>
      value == null || value.isEmpty ? prompt : '$prompt <$value>';

  // The lack of blocks is said here, as phones don't show the history.
  @override
  String get prompt =>
      _blocks.isEmpty ? s.noteNoBlocks : _withDefault(namePrompt, _last?.name);

  @override
  bool get acceptsText => _block == null;

  /// How many blocks to offer; any other can be typed.
  static const _offered = 30;

  @override
  List<String> get options => _block == null
      ? [
          for (final b in {?_last, ..._blocks}.take(_offered)) b.name,
        ]
      : super.options;

  @override
  void text(String t) {
    final n = t.trim();
    if (n.isEmpty && _last == null) return finish();
    _block = n.isEmpty
        ? _last
        : _blocks
              .where((b) => b.name.toUpperCase() == n.toUpperCase())
              .firstOrNull;
    if (_block == null) {
      c.note(s.noteNoSuchBlock(n));
    } else {
      chosen();
    }
  }

  /// Goes ahead with the block of the selected reference, if there is one.
  void _takeSelected() {
    final names = {
      for (final e in c.selection)
        if (e is CadInsert) e.block.toUpperCase(),
    };
    if (names.length != 1) return;
    _block = _blocks
        .where((b) => b.name.toUpperCase() == names.single)
        .firstOrNull;
    if (_block != null) chosen();
  }
}

/// BEDIT: opens a block, the selected one or by name, to change it.
class BlockEditCommand extends _NamedBlockCommand {
  BlockEditCommand(super.c);

  @override
  String get name => 'BEDIT';

  @override
  String get namePrompt => s.promptEditBlock;

  @override
  void started() => _takeSelected();

  @override
  void chosen() {
    finish();
    c.editBlock(_block!.name);
  }
}

/// BCLOSE: leaves the block being edited.
class BlockCloseCommand extends CadCommand {
  BlockCloseCommand(super.c);

  @override
  String get name => 'BCLOSE';

  @override
  String get prompt => '';

  @override
  void started() {
    finish();
    c.closeBlock();
  }
}

/// ATTSYNC: gives the references of a block the attributes it defines now.
class AttributeSyncCommand extends _NamedBlockCommand {
  AttributeSyncCommand(super.c);

  @override
  String get name => 'ATTSYNC';

  @override
  String get namePrompt => s.promptSyncBlock;

  @override
  void started() {
    _block = c.editedBlock;
    _block == null ? _takeSelected() : chosen();
  }

  @override
  void chosen() {
    finish();
    c.note(s.noteAttributesUpdated(c.updateAttributes(_block!)));
  }
}

/// INSERT: a block's name, where it goes, and a value for each of its
/// attributes.
class InsertCommand extends _NamedBlockCommand {
  InsertCommand(super.c);

  double _scale = 1, _rotation = 0;

  /// The option whose value is being typed: S or R.
  String? _typing;

  Offset? _at;

  /// The attributes still to ask for, and the answers.
  final _questions = <CadAttributeDefinition>[];
  final _values = <CadAttributeDefinition, String>{};

  @override
  bool get atHeight => true;

  @override
  String get name => 'INSERT';

  @override
  String get namePrompt => s.promptInsertName;

  @override
  List<CadBlock> choices() => [
    for (final b in super.choices())
      if (!c.wouldNest([
        CadInsert(c.newProps, block: b.name, position: CadVec3.zero),
      ]))
        b,
  ];

  static String _number(double v) =>
      v.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');

  @override
  String get prompt {
    if (_block == null) return super.prompt;
    if (_typing == 'S') {
      return _NamedBlockCommand._withDefault(
        s.promptScaleFactor,
        _number(_scale),
      );
    }
    if (_typing == 'R') {
      return _NamedBlockCommand._withDefault(
        s.promptRotationAngle,
        _number(_rotation * 180 / math.pi),
      );
    }
    if (_at == null || _questions.isEmpty) return s.promptInsertionPoint;
    final q = _questions.first;
    return _NamedBlockCommand._withDefault(
      q.prompt.isEmpty ? q.tag : q.prompt,
      q.text,
    );
  }

  @override
  bool get acceptsText => _block == null || _at != null;

  @override
  List<String> get keywords => _block == null || _at != null || _typing != null
      ? const []
      : const ['Scale', 'Rotate'];

  @override
  bool keyword(String k) {
    if (keywords.isEmpty || (k != 'S' && k != 'R')) return false;
    _typing = k;
    return true;
  }

  @override
  void text(String t) {
    if (_block == null) return super.text(t);
    final q = _questions.removeAt(0);
    if (t.isNotEmpty) _values[q] = t;
    if (_questions.isEmpty) _place();
  }

  @override
  bool value(double v) {
    switch (_typing) {
      case 'S' when v > 0:
        _scale = v;
      case 'R':
        _rotation = v * math.pi / 180;
      default:
        return false;
    }
    _typing = null;
    return true;
  }

  @override
  void enter() => _typing == null ? finish() : _typing = null;

  @override
  void point(Offset p) {
    if (_block == null || _at != null || _typing != null) return;
    _at = p;
    _questions.addAll(
      _block!.attributeDefinitions.where((d) => !d.constant && !d.preset),
    );
    if (_questions.isEmpty) _place();
  }

  CadInsert _insert(Offset at) => insertOf(
    _block!,
    c.newProps,
    position: _v(at),
    scale: _scale,
    rotation: _rotation,
    values: _values,
  );

  void _place() {
    c.lastInserted = _block!.name;
    c.addEntities([_insert(_at!)], label: s.commandInsert);
    finish();
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      _block == null ? const [] : [_insert(_at ?? cursor)];
}

class MTextCommand extends CadCommand {
  MTextCommand(super.c);

  Offset? _corner;
  bool _askHeight = false, _askStyle = false;
  (Offset, double)? _box;
  final _lines = <String>[];

  @override
  bool get atHeight => true;

  @override
  String get name => 'MTEXT';

  @override
  String get prompt => _askStyle
      ? s.promptTextStyle(c.textStyle.name)
      : _askHeight
      ? s.promptTextHeight(c.formatLength(c.textHeight))
      : _corner == null
      ? s.promptFirstCorner
      : _box == null
      ? s.promptMtextCorner
      : _lines.isEmpty
      ? s.promptEnterText
      : s.promptMtextNext;

  @override
  List<String> get keywords => _askHeight || _askStyle || _box != null
      ? const []
      : _corner == null
      ? const ['Style']
      : const ['Height', 'Style'];

  @override
  Offset? get base => _box == null ? _corner : null;

  @override
  bool get acceptsText => _askStyle || _box != null;

  @override
  bool keyword(String k) {
    if (keywords.isEmpty) return false;
    return switch (k) {
      'H' when _corner != null => _askHeight = true,
      'S' => _askStyle = true,
      _ => false,
    };
  }

  /// The top left of the box and its width.
  (Offset, double) _boxTo(Offset p) {
    final a = _corner!;
    return (
      Offset(math.min(a.dx, p.dx), math.max(a.dy, p.dy)),
      (p.dx - a.dx).abs(),
    );
  }

  @override
  void point(Offset p) {
    if (_askStyle) return;
    final a = _corner;
    if (a == null) {
      _corner = p;
    } else if (_askHeight) {
      final h = (p - a).distance;
      if (h > 0) value(h);
    } else if (_box == null && p.dx != a.dx) {
      _box = _boxTo(p);
    }
  }

  @override
  bool value(double v) {
    final a = _corner;
    if (a == null) return false;
    if (_askHeight) {
      if (v <= 0) return false;
      c.textHeight = v;
      _askHeight = false;
      _height = v;
      return true;
    }
    // A width to wrap at; 0 doesn't wrap.
    if (v < 0) return false;
    _box = (a, v);
    return true;
  }

  @override
  void enter() {
    if (_askStyle) {
      _askStyle = false;
    } else if (_askHeight) {
      _askHeight = false;
    } else {
      finish();
    }
  }

  @override
  void text(String t) {
    if (_askStyle) {
      _askStyle = !_chooseStyle(c, t);
      return;
    }
    if (t.isNotEmpty) {
      _lines.add(t);
      return;
    }
    if (_lines.isNotEmpty) {
      c.addEntities([_make(_box!, _lines)], label: s.entityMText);
    }
    finish();
  }

  /// Asked for, over that of the style.
  double? _height;

  CadMText _make((Offset, double) box, List<String> lines) {
    final own = c.textStyle.height;
    return CadMText(
      c.newProps,
      text: escapeMText(lines.join('\n')),
      position: _v(box.$1),
      height: _height ?? (own > 0 ? own : c.textHeight),
      width: box.$2,
      style: c.textStyle.name,
    );
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final a = _corner;
    if (a == null) return const [];
    final box = _box;
    if (box != null) {
      return [
        _make(box, _lines.isEmpty ? [s.entityMText] : _lines),
      ];
    }
    if (_askHeight) return const [];
    return [
      CadPolyline(
        c.newProps,
        vertices: [
          CadPolylineVertex(a.dx, a.dy),
          CadPolylineVertex(cursor.dx, a.dy),
          CadPolylineVertex(cursor.dx, cursor.dy),
          CadPolylineVertex(a.dx, cursor.dy),
        ],
        closed: true,
      ),
      _make(_boxTo(cursor), [s.entityMText]),
    ];
  }

  @override
  String? readout(Offset cursor) => _askHeight ? super.readout(cursor) : null;
}

// --- modifying ---

/// A command that works on a selection: uses the current one, or asks
/// for objects first (Enter accepts them).
abstract class _SelectionCommand extends CadCommand {
  _SelectionCommand(super.c) : _selecting = c.selection.isEmpty;

  bool _selecting;

  @override
  bool get selecting => _selecting;

  String get selectedPrompt;

  @override
  String get prompt =>
      _selecting ? c.selectionPrompt ?? s.promptSelectObjects : selectedPrompt;

  /// Called once the selection is settled.
  void begin() {}

  void _begin() {
    c.rememberSelection();
    begin();
  }

  @override
  void started() {
    if (!_selecting) _begin();
  }

  @override
  void enter() {
    if (_selecting) {
      if (c.selection.isEmpty) {
        finish();
      } else {
        _selecting = false;
        _begin();
      }
    } else {
      finish();
    }
  }
}

class EraseCommand extends _SelectionCommand {
  EraseCommand(super.c);

  @override
  String get name => 'ERASE';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    c.eraseSelection();
    finish();
  }
}

/// ZOOM's Object option with nothing selected yet: asks for the objects.
class ZoomObjectCommand extends _SelectionCommand {
  ZoomObjectCommand(super.c);

  @override
  String get name => 'ZOOM';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    c.zoomToSelection();
    finish();
  }
}

class MoveCommand extends _SpaceCommand {
  MoveCommand(super.c, {this.copy = false, this.along = false});

  /// Whether copies are left where they are put, one after another.
  bool copy;

  /// Whether it can be kept to an axis (3DMOVE).
  final bool along;

  CadVec3? _from;
  CadHold? _kept;

  /// What the pointer took hold of, from the middle of the selection.
  CadVec3? _grabbed;

  /// Starts with the pointer at [from] on [kept], a handle on [middle].
  void grab(CadHold kept, CadVec3 from, CadVec3 middle) {
    _kept = kept;
    _from = from;
    _grabbed = from - middle;
  }

  @override
  bool get byHandle => _grabbed != null;

  @override
  String? readout(Offset cursor) {
    final p = _to(_cursor(cursor));
    return _from == null ? null : _readoutTo(p);
  }

  /// Snapped to something, the middle of the selection goes there.
  CadVec3 _to(CadVec3 p) => switch (_grabbed) {
    final d? when c.pointer.value?.snap != null => p + d,
    _ => p,
  };

  @override
  (CadVec3, Set<CadHandleKind>)? get handles =>
      selecting || !along || _from == null || _kept != null
      ? null
      : (_from!, const {CadHandleKind.move, CadHandleKind.slide});

  @override
  void takeHandle(CadHandle h) => _kept = h.kind == CadHandleKind.move
      ? CadLineHold(_from!, h.direction)
      : CadPlaneHold(_from!, h.direction);

  @override
  void point(Offset p) => place(_to(CadVec3(p.dx, p.dy, c.height)));

  @override
  String get name => along ? '3DMOVE' : (copy ? 'COPY' : 'MOVE');

  @override
  List<String> get keywords => selecting || !along || _from == null
      ? const []
      : [..._axisWords, if (_kept != null) 'Free', if (!copy) 'Copy'];

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    if (k == 'C') {
      copy = true;
    } else {
      final axis = _axisOf(k);
      _kept = axis == null ? null : CadLineHold(_from!, axis);
    }
    return true;
  }

  @override
  CadHold? get hold => selecting ? null : _kept;

  @override
  String get selectedPrompt => _from == null
      ? s.promptBasePoint
      : (copy ? s.promptSecondPointOrEnter : s.promptSecondPoint);

  @override
  CadVec3? get baseInSpace => selecting ? null : _from;

  static CadMatrix _by(CadVec3 d) => CadMatrix.translation(d.x, d.y, d.z);

  @override
  void place(CadVec3 p) {
    final from = _from;
    if (from == null) {
      _from = p;
      return;
    }
    if (p == from && !copy) return finish();
    c.transformSelection(
      _by(p - from),
      copy: copy,
      label: commandLabel(copy ? 'COPY' : name, s),
    );
    if (!copy) finish();
  }

  @override
  bool get carries => !copy;

  @override
  CadMatrix? previewMatrix(Offset cursor) =>
      _from == null ? null : _by(_to(_cursor(cursor)) - _from!);

  @override
  List<CadEntity> preview(Offset cursor) => _from == null
      ? const []
      : [
          if (_kept case CadLineHold(:final direction))
            _axisLine(_from!, direction),
          CadLine(c.newProps, start: _from!, end: _to(_cursor(cursor))),
        ];
}

/// ROTATE and SCALE: a base point, then an amount. The amount can instead
/// be how a reference (an angle or a length, typed or picked as two
/// points) is to end up.
abstract class _ReferenceCommand extends _SpaceCommand {
  _ReferenceCommand(super.c);

  CadVec3? _base;
  bool _copy = false;

  /// True while asking for the reference.
  bool _asking = false;
  double? _reference;

  /// The new value is picked as two points, not from the base point.
  bool _byPoints = false;

  /// First of two picked points.
  CadVec3? _from;

  /// What the points [a] and [b] give, or null when they give nothing.
  double? measure(CadVec3 a, CadVec3 b);

  /// What the typed number [v] means.
  double typed(double v) => v;

  /// The reference Enter accepts.
  double get defaultReference;

  /// How much to transform by for [v], measured against the reference.
  double amount(double v);

  /// Null when [amount] is no use.
  CadMatrix? matrix(double amount);

  String amountLabel(double amount);

  String get amountPrompt;
  String get referencePrompt;
  String get targetPrompt;

  @override
  String get selectedPrompt => _base == null
      ? s.promptBasePoint
      : _from != null
      ? s.promptSecondPoint
      : _asking
      ? referencePrompt
      : _byPoints
      ? s.promptFirstPoint
      : _reference != null
      ? targetPrompt
      : amountPrompt;

  @override
  List<String> get keywords =>
      selecting || _base == null || _asking || _byPoints
      ? const []
      : _reference != null
      ? const ['Points']
      : [if (!_copy) 'Copy', 'Reference'];

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'C':
        _copy = true;
      case 'R':
        _asking = true;
      case 'P':
        _byPoints = true;
    }
    return true;
  }

  @override
  CadVec3? get baseInSpace => selecting
      ? null
      : _asking || _byPoints
      ? _from
      : _base;

  /// `@` is the base point when picking what to measure, as in AutoCAD.
  @override
  CadVec3? get lastInSpace => selecting ? null : baseInSpace ?? _base;

  @override
  void place(CadVec3 p) {
    if (_base == null) {
      _base = p;
      return;
    }
    final from = baseInSpace;
    if (from == null) {
      _from = p;
      return;
    }
    final v = measure(from, p);
    if (v != null) _take(v);
  }

  void _take(double v) {
    if (_asking) {
      _reference = v;
      _asking = false;
      _from = null;
      return;
    }
    final m = matrix(amount(v));
    if (m == null) return;
    c.transformSelection(m, copy: _copy, label: commandLabel(name, s));
    finish();
  }

  @override
  bool value(double v) {
    if (selecting || _base == null) return false;
    // The second of two points can be a distance from the first.
    if (_from != null) return super.value(v);
    if (_asking && matrix(typed(v)) == null) return false;
    _take(typed(v));
    return true;
  }

  @override
  void enter() {
    if (_asking) {
      _take(defaultReference);
    } else {
      super.enter();
    }
  }

  double? _amountAt(Offset cursor) {
    final from = baseInSpace;
    if (from == null || _asking) return null;
    final v = measure(from, _cursor(cursor));
    return v == null ? null : amount(v);
  }

  @override
  bool get carries => !_copy;

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    final a = _amountAt(cursor);
    return a == null ? null : matrix(a);
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final from = baseInSpace;
    return from == null
        ? const []
        : [CadLine(c.newProps, start: from, end: _cursor(cursor))];
  }

  @override
  String? readout(Offset cursor) {
    if (_asking) return super.readout(cursor);
    final a = _amountAt(cursor);
    return a == null ? null : amountLabel(a);
  }
}

class RotateCommand extends _ReferenceCommand {
  RotateCommand(super.c);

  @override
  String get name => 'ROTATE';

  @override
  String get amountPrompt => s.promptRotationAngle;

  @override
  String get referencePrompt => s.promptReferenceAngle;

  @override
  String get targetPrompt => s.promptNewAngle;

  @override
  double? measure(CadVec3 a, CadVec3 b) =>
      a.x == b.x && a.y == b.y ? null : math.atan2(b.y - a.y, b.x - a.x);

  @override
  double typed(double v) => v * math.pi / 180;

  @override
  double get defaultReference => 0;

  @override
  double amount(double v) => v - (_reference ?? 0);

  @override
  CadMatrix matrix(double amount) =>
      CadTransforms.rotate(_base!.x, _base!.y, amount);

  @override
  String amountLabel(double amount) {
    final a = math.atan2(math.sin(amount), math.cos(amount));
    return '${(a * 180 / math.pi).toStringAsFixed(1)}°';
  }
}

class ScaleCommand extends _ReferenceCommand {
  ScaleCommand(super.c, {this.name = 'SCALE'});

  @override
  final String name;

  CadHold? _kept;

  /// Starts with the pointer at [from] on [kept], a handle on [middle].
  void grab(CadHold kept, CadVec3 from, CadVec3 middle) {
    _kept = kept;
    _base = middle;
    _reference = (from - middle).length;
  }

  @override
  CadHold? get hold => _kept;

  @override
  bool get byHandle => _kept != null;

  /// A number is the factor, not the new length of what the handle is at.
  @override
  double typed(double v) => _kept == null ? v : v * _reference!;

  @override
  String get amountPrompt => s.promptScaleFactor;

  @override
  String get referencePrompt => s.promptReferenceLength;

  @override
  String get targetPrompt =>
      _kept == null ? s.promptNewLength : s.promptScaleFactor;

  @override
  List<String> get keywords =>
      _kept == null ? super.keywords : [if (!_copy) 'Copy'];

  /// Picking a point scales by its distance from the base point in
  /// drawing units, as AutoCAD does.
  @override
  double? measure(CadVec3 a, CadVec3 b) =>
      (b - a).length == 0 ? null : (b - a).length;

  @override
  double get defaultReference => 1;

  @override
  double amount(double v) => v / (_reference ?? 1);

  @override
  CadMatrix? matrix(double amount) =>
      amount <= 0 ? null : CadTransforms.resize(_base!, amount);

  @override
  String amountLabel(double amount) => '× ${amount.toStringAsPrecision(4)}';
}

class MirrorCommand extends _SelectionCommand {
  MirrorCommand(super.c);

  Offset? _a, _b;

  @override
  String get name => 'MIRROR';

  @override
  String get selectedPrompt => _a == null
      ? s.promptMirrorFirst
      : _b == null
      ? s.promptMirrorSecond
      : s.promptEraseSource;

  @override
  List<String> get keywords => _b == null ? const [] : const ['Yes', 'No'];

  @override
  Offset? get base => selecting ? null : (_b == null ? _a : null);

  @override
  void point(Offset p) {
    if (_a == null) {
      _a = p;
    } else if (_b == null && p != _a) {
      _b = p;
    }
  }

  void _apply(bool erase) {
    final m = CadTransforms.mirror(_a!.dx, _a!.dy, _b!.dx, _b!.dy);
    c.transformSelection(m, copy: !erase, label: s.commandMirror);
    finish();
  }

  @override
  bool keyword(String k) {
    if (_b == null) return false;
    if (k == 'Y' || k == 'N') {
      _apply(k == 'Y');
      return true;
    }
    return false;
  }

  @override
  void enter() {
    if (_b != null) {
      _apply(false);
    } else {
      super.enter();
    }
  }

  @override
  CadMatrix? previewMatrix(Offset cursor) {
    final a = _a;
    if (a == null) return null;
    final b = _b ?? cursor;
    if (b == a) return null;
    return CadTransforms.mirror(a.dx, a.dy, b.dx, b.dy);
  }

  @override
  List<CadEntity> preview(Offset cursor) => _a == null
      ? const []
      : [CadLine(c.newProps, start: _v(_a!), end: _v(_b ?? cursor))];
}

/// OFFSET: a distance, then pick an object and a side, repeatedly.
class OffsetCommand extends CadCommand {
  OffsetCommand(super.c);

  double? _distance;
  CadEntity? _source;

  @override
  String get name => 'OFFSET';

  @override
  String get prompt => _distance == null
      ? (c.offsetDistance == null
            ? s.promptOffsetDistance
            : s.promptOffsetDistanceDefault(c.formatLength(c.offsetDistance!)))
      : _source == null
      ? s.promptOffsetSelect
      : s.promptOffsetSide;

  @override
  bool get picksObjects => _distance != null && _source == null;

  @override
  bool value(double v) {
    if (_distance != null || v <= 0) return false;
    _distance = c.offsetDistance = v;
    return true;
  }

  @override
  void enter() {
    if (_distance == null && c.offsetDistance != null) {
      _distance = c.offsetDistance;
    } else {
      finish();
    }
  }

  @override
  void point(Offset p) {
    final d = _distance;
    if (d == null) return;
    final src = _source;
    if (src == null) {
      final e = c.entityAt(p);
      if (e != null && offsetEntity(e, d, p.dx, p.dy) != null) {
        _source = e;
        c.select([e]);
      }
      return;
    }
    final made = offsetEntity(src, d, p.dx, p.dy)!;
    if (made.isEmpty) {
      c.note(s.noteOffsetNothing);
    } else {
      c.addEntities(made, label: s.commandOffset, select: false);
    }
    _source = null;
    c.clearSelection();
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final src = _source, d = _distance;
    if (src == null || d == null) return const [];
    return offsetEntity(src, d, cursor.dx, cursor.dy)!;
  }

  @override
  String? readout(Offset cursor) => null;
}

/// Parses typed coordinates: `x,y`, `x,y,z` (the height isn't used), `@dx,dy`, `d<angle` and `@d<angle`
/// (angles in degrees). Relative forms are relative to [last], and `@`
/// alone is [last] itself. Returns null for anything else.
Offset? parsePoint(String s, Offset? last) {
  final t = s.replaceAll(' ', '');
  if (t == '@') return last;
  final rel = t.startsWith('@');
  final body = rel ? t.substring(1) : t;
  Offset? p;
  final comma = body.split(',');
  if (comma.length == 2 ||
      comma.length == 3 && double.tryParse(comma[2]) != null) {
    final x = double.tryParse(comma[0]), y = double.tryParse(comma[1]);
    if (x != null && y != null) p = Offset(x, y);
  }
  final polar = body.split('<');
  if (p == null && polar.length == 2) {
    final d = double.tryParse(polar[0]), a = double.tryParse(polar[1]);
    if (d != null && a != null) {
      final r = a * math.pi / 180;
      p = Offset(d * math.cos(r), d * math.sin(r));
    }
  }
  if (p == null) return null;
  if (rel) return (last ?? Offset.zero) + p;
  return p;
}

/// TRIM and EXTEND in AutoCAD's quick mode: every visible object is a
/// cutting edge or boundary; click the part to trim or the end to extend.
class TrimCommand extends CadCommand {
  TrimCommand(super.c, {this.extend = false});

  final bool extend;

  @override
  String get name => extend ? 'EXTEND' : 'TRIM';

  @override
  String get prompt => extend ? s.promptExtendSelect : s.promptTrimSelect;

  @override
  bool get picksObjects => true;

  @override
  void point(Offset p) {
    final e = c.entityAt(p);
    if (e == null) return;
    if (extend) {
      final n = extendEntity(e, c.edgesFor(e, everywhere: true), p.dx, p.dy);
      if (n == null) {
        c.note(s.noteNoBoundary);
      } else {
        c.replaceEntity(e, n, label: s.commandExtend);
      }
      return;
    }
    final pieces = trimEntity(e, c.edgesFor(e), p.dx, p.dy);
    if (pieces == null) {
      c.note(s.noteNoCuttingEdge);
    } else {
      c.replaceWithPieces(e, pieces, label: s.commandTrim);
    }
  }
}

/// What FILLET and CHAMFER share: they change one corner, or with Multiple
/// one after another until Enter, or every corner of a polyline.
mixin _CornerCommand on CadCommand {
  CadEntity? _first;
  Offset? _firstAt;
  bool _polyline = false, _multiple = false;

  /// How many times something was changed, for Undo.
  int _made = 0;

  /// Whether a radius or distance is being typed.
  bool get _asking;

  /// The option that asks for it.
  String get _setting;

  String get _objectPrompt;

  @override
  String get prompt => _polyline ? s.promptPolyline2d : _objectPrompt;

  @override
  List<String> get keywords => _first != null || _asking || _polyline
      ? const []
      : [
          if (_made > 0) 'Undo',
          'Polyline',
          _setting,
          if (!_multiple) 'Multiple',
        ];

  @override
  bool get picksObjects => !_asking;

  void _ask();

  @override
  bool keyword(String k) {
    if (!keywords.any((name) => keyFor(name) == k)) return false;
    switch (k) {
      case 'P':
        _polyline = true;
      case 'M':
        _multiple = true;
      case 'U':
        // Keeps the command, which controller.undo() would cancel.
        c.session.undo();
        _made--;
      default:
        _ask();
    }
    return true;
  }

  /// [e] with all its corners changed; null when it has none.
  CadCutCorners? _cutAll(CadPolyline e);

  /// Applies a change, and starts on the next corner or finishes.
  void _apply(CadFillet r) {
    c.clearSelection();
    c.session.change(
      c.entities,
      label: commandLabel(name, s),
      replace: r.replace,
      remove: r.remove,
      add: r.add,
    );
    _made++;
    _first = null;
    _polyline = false;
    if (!_multiple) finish();
  }

  /// Changes every corner of the polyline at [p].
  void _pickPolyline(Offset p) {
    final e = c.entityAt(p);
    if (e == null) return;
    final made = e is CadPolyline ? _cutAll(e) : null;
    if (made == null) {
      c.note(s.promptPolyline2d);
      return;
    }
    c.note(s.noteCornersCut(made.cut, made.left));
    if (made.cut == 0) return;
    _apply((replace: {e: made.polyline}, remove: const [], add: const []));
  }
}

/// FILLET between two lines, arcs, circles or polyline segments, with a
/// radius (0 makes a sharp corner).
class FilletCommand extends CadCommand with _CornerCommand {
  FilletCommand(super.c);

  bool _askRadius = false;

  @override
  String get name => 'FILLET';

  @override
  bool get _asking => _askRadius;

  @override
  String get _setting => 'Radius';

  @override
  void _ask() => _askRadius = true;

  @override
  CadCutCorners? _cutAll(CadPolyline e) => filletPolyline(e, c.filletRadius);

  @override
  String get _objectPrompt => _askRadius
      ? s.promptFilletRadius(c.formatLength(c.filletRadius))
      : _first == null
      ? s.promptFilletFirst(c.formatLength(c.filletRadius))
      : s.promptFilletSecond;

  @override
  bool value(double v) {
    if (!_askRadius || v < 0) return false;
    c.filletRadius = v;
    _askRadius = false;
    return true;
  }

  @override
  void enter() {
    if (_askRadius) {
      _askRadius = false;
    } else {
      finish();
    }
  }

  @override
  void point(Offset p) {
    if (_askRadius) return;
    if (_polyline) return _pickPolyline(p);
    final e = c.entityAt(p);
    if (e == null) return;
    if (!canFillet(e)) {
      c.note(s.noteFilletUnsupported);
      return;
    }
    final first = _first;
    if (first == null) {
      _first = e;
      _firstAt = p;
      c.select([e]);
      return;
    }
    // Two segments of one polyline have a corner between them.
    if (identical(first, e) && e is! CadPolyline) return;
    final r = filletEntities(
      first,
      (_firstAt!.dx, _firstAt!.dy),
      e,
      (p.dx, p.dy),
      c.filletRadius,
    );
    if (r == null) {
      c.note(s.noteFilletFailed);
      return;
    }
    _apply(r);
  }
}

/// CHAMFER between two lines, with a distance along each (0 and 0 make a
/// sharp corner).
class ChamferCommand extends CadCommand with _CornerCommand {
  ChamferCommand(super.c);

  /// Which distance is being asked for (1 or 2), or 0.
  int _distance = 0;

  @override
  String get name => 'CHAMFER';

  @override
  bool get _asking => _distance != 0;

  @override
  String get _setting => 'Distance';

  @override
  void _ask() => _distance = 1;

  @override
  CadCutCorners? _cutAll(CadPolyline e) =>
      chamferPolyline(e, c.chamferDistances.$1, c.chamferDistances.$2);

  @override
  String get _objectPrompt => switch (_distance) {
    1 => s.promptChamferDistance1(c.formatLength(c.chamferDistances.$1)),
    2 => s.promptChamferDistance2(c.formatLength(c.chamferDistances.$2)),
    _ =>
      _first == null
          ? s.promptChamferFirst(
              c.formatLength(c.chamferDistances.$1),
              c.formatLength(c.chamferDistances.$2),
            )
          : s.promptChamferSecond,
  };

  @override
  bool value(double v) {
    if (_distance == 0 || v < 0) return false;
    if (_distance == 1) {
      // The second distance defaults to the first.
      c.chamferDistances = (v, v);
      _distance = 2;
    } else {
      c.chamferDistances = (c.chamferDistances.$1, v);
      _distance = 0;
    }
    return true;
  }

  @override
  void enter() {
    if (_distance == 0) {
      finish();
    } else {
      _distance = _distance == 1 ? 2 : 0;
    }
  }

  @override
  void point(Offset p) {
    if (_distance != 0) return;
    if (_polyline) return _pickPolyline(p);
    final e = c.entityAt(p);
    if (e == null) return;
    if (e is! CadLine && (e is! CadPolyline || e.is3d)) {
      c.note(s.noteChamferUnsupported);
      return;
    }
    final first = _first;
    if (first == null) {
      _first = e;
      _firstAt = p;
      c.select([e]);
      return;
    }
    if (identical(first, e) && e is CadLine) return;
    final r = _chamfer(first, e, p);
    if (r == null) {
      c.note(s.noteChamferFailed);
      return;
    }
    _apply(r);
  }

  /// Two lines, or two segments of one polyline.
  CadFillet? _chamfer(CadEntity first, CadEntity e, Offset p) {
    final (d1, d2) = c.chamferDistances;
    final at = (_firstAt!.dx, _firstAt!.dy), to = (p.dx, p.dy);
    if (first is CadLine && e is CadLine) {
      final r = chamferLines(first, at, e, to, d1, d2);
      if (r == null) return null;
      final (a, b, edge) = r;
      return (replace: {first: a, e: b}, remove: const [], add: [?edge]);
    }
    if (e is! CadPolyline || !identical(first, e)) return null;
    final made = chamferPolylineCorner(e, at, to, d1, d2);
    return made == null
        ? null
        : (replace: {e: made}, remove: const [], add: const []);
  }
}

/// BREAK: takes out the part of an object between two points. The pick is
/// the first point unless First gives another; the same point twice
/// splits the object there.
class BreakCommand extends CadCommand {
  BreakCommand(super.c);

  CadEntity? _source;
  Offset? _from;

  @override
  String get name => 'BREAK';

  @override
  String get prompt => _source == null
      ? s.promptBreakSelect
      : _from == null
      ? s.promptBreakFirst
      : s.promptBreakSecond;

  @override
  List<String> get keywords =>
      _source != null && _from != null ? const ['First'] : const [];

  @override
  bool get picksObjects => _source == null;

  @override
  Offset? get base => _from;

  @override
  bool keyword(String k) {
    if (k != 'F' || keywords.isEmpty) return false;
    _from = null;
    return true;
  }

  List<CadEntity>? _pieces(Offset to) =>
      breakEntity(_source!, (_from!.dx, _from!.dy), (to.dx, to.dy));

  @override
  void point(Offset p) {
    final src = _source;
    if (src == null) {
      final e = c.entityAt(p);
      if (e == null) return;
      if (!canBreak(e)) {
        c.note(s.noteBreakUnsupported);
        return;
      }
      _source = e;
      _from = p;
      c.select([e]);
    } else if (_from == null) {
      _from = p;
    } else {
      final pieces = _pieces(p);
      if (pieces == null) {
        c.note(s.noteBreakFailed);
        return;
      }
      c.clearSelection();
      c.replaceWithPieces(src, pieces, label: s.commandBreak);
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      _source == null || _from == null ? const [] : _pieces(cursor) ?? const [];

  @override
  String? readout(Offset cursor) => null;
}

class ExplodeCommand extends _SelectionCommand {
  ExplodeCommand(super.c);

  @override
  String get name => 'EXPLODE';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final changes = <CadEntity, List<CadEntity>>{};
    for (final e in c.selection) {
      final parts = explodeEntity(e, c.drawing);
      if (parts != null && parts.isNotEmpty) changes[e] = parts;
    }
    if (changes.isEmpty) {
      c.note(s.noteNothingExplodes);
    } else {
      c.explode(changes);
      if (changes.length < c.selection.length) {
        c.note(s.noteNotExploded(c.selection.length - changes.length));
      }
    }
    finish();
  }
}

/// Rectangular ARRAY: rows, columns and their spacing.
class ArrayCommand extends _SelectionCommand {
  ArrayCommand(super.c);

  int? _rows, _cols;
  double? _rowGap;

  @override
  String get name => 'ARRAY';

  @override
  String get selectedPrompt => _rows == null
      ? s.promptArrayRows
      : _cols == null
      ? s.promptArrayColumns
      : _rowGap == null
      ? s.promptArrayRowGap
      : s.promptArrayColumnGap;

  double get _size {
    final b = c.pickIndex.boundsOfAll(c.selection);
    return b.isEmpty ? 1 : math.max(b.width, b.height) * 1.5;
  }

  @override
  bool value(double v) {
    if (selecting) return false;
    if (_rows == null) {
      if (v < 1) return false;
      _rows = v.round();
    } else if (_cols == null) {
      if (v < 1) return false;
      _cols = v.round();
    } else if (_rowGap == null) {
      _rowGap = v;
    } else {
      _make(v);
    }
    return true;
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    if (_rows == null) {
      _rows = 1;
    } else if (_cols == null) {
      _cols = 4;
    } else if (_rowGap == null) {
      _rowGap = _size;
    } else {
      _make(_size);
    }
  }

  void _make(double colGap) {
    final copies = rectangularArray(
      c.selection,
      _rows!,
      _cols!,
      colGap,
      _rowGap!,
    );
    c.addEntities(copies, label: s.commandArray);
    finish();
  }
}

/// ARRAYPOLAR: copies round a centre point.
class PolarArrayCommand extends _SelectionCommand {
  PolarArrayCommand(super.c);

  Offset? _center;
  int? _count;

  @override
  String get name => 'ARRAYPOLAR';

  @override
  String get selectedPrompt => _center == null
      ? s.promptPolarCenter
      : _count == null
      ? s.promptPolarCount
      : s.promptPolarAngle;

  @override
  Offset? get base => selecting ? null : _center;

  @override
  void point(Offset p) {
    _center ??= p;
  }

  @override
  bool value(double v) {
    if (_center == null) return false;
    if (_count == null) {
      if (v < 2) return false;
      _count = v.round();
      return true;
    }
    _make(v * math.pi / 180);
    return true;
  }

  @override
  void enter() {
    if (selecting) return super.enter();
    if (_center == null) return;
    if (_count == null) {
      _count = 6;
    } else {
      _make(2 * math.pi);
    }
  }

  void _make(double fill) {
    final copies = polarArray(
      c.selection,
      _center!.dx,
      _center!.dy,
      _count!,
      fill,
    );
    c.addEntities(copies, label: s.commandArray);
    finish();
  }
}

/// How a command's dimensions look, settled when it starts: the current
/// style, or one sized to suit the current text height.
class _DimLook {
  _DimLook(CadViewController c) : this._(c, c.newDimensionStyle);

  _DimLook._(CadViewController c, CadDimStyle? current)
    : style = current ?? c.drawing.dimStyle('Standard') ?? _standard,
      textHeight = current == null ? c.textHeight : null;

  static const _standard = CadDimStyle('Standard');

  final CadDimStyle style;
  final double? textHeight;

  /// The style with the sizes that dimensions get from it.
  CadDimStyle get sized => switch (textHeight) {
    final h? => sizedDimStyle(style, h),
    null => style,
  };

  /// Adds [e], attached to what it measures, and its style when the drawing
  /// has none of that name.
  void add(CadViewController c, CadDimension e) => c.addEntities(
    [c.attached(e)],
    label: c.strings.commandDimension,
    define: CadDefinitions(
      dimStyles: [if (c.drawing.dimStyle(style.name) == null) sized],
    ),
  );
}

/// DIMLINEAR and DIMALIGNED: two extension line origins, then where the
/// dimension line goes. A linear dimension is horizontal or vertical
/// depending on which side of the points the line is placed.
class DimensionCommand extends CadCommand {
  DimensionCommand(super.c, {this.aligned = false});

  final bool aligned;
  late final _look = _DimLook(c);
  late final _style = c.dimensionStyleFor(_look.style, _v(_p1!), _v(_p2!));
  Offset? _p1, _p2;

  @override
  bool get atHeight => true;

  @override
  String get name => aligned ? 'DIMALIGNED' : 'DIMLINEAR';

  /// The other kinds of dimension, as AutoCAD's DIM offers them. Angular
  /// comes before the other word that starts with A.
  static const _others = {
    'Angular': 'DIMANGULAR',
    'aliGned': 'DIMALIGNED',
    'Radius': 'DIMRADIUS',
    'Diameter': 'DIMDIAMETER',
    'Ordinate': 'DIMORDINATE',
    'Continue': 'DIMCONTINUE',
    'Baseline': 'DIMBASELINE',
  };

  @override
  List<String> get keywords => _p1 == null && !aligned
      ? [..._others.keys, if (c.hostCommands.containsKey('DIMSTYLE')) 'Style']
      : const [];

  @override
  bool keyword(String k) {
    if (k == 'S') return c.runCommand('DIMSTYLE');
    for (final e in _others.entries) {
      if (keyFor(e.key) == k) return c.runCommand(e.value);
    }
    return false;
  }

  @override
  String get prompt => _p1 == null
      ? s.promptDimFirst
      : _p2 == null
      ? s.promptDimSecond
      : s.promptDimLocation;

  @override
  Offset? get base => _p2 ?? _p1;

  /// Null for along the two points.
  double? _direction(Offset at) {
    if (aligned) return null;
    final a = _p1!, b = _p2!;
    final inX = at.dx >= math.min(a.dx, b.dx) && at.dx <= math.max(a.dx, b.dx);
    final inY = at.dy >= math.min(a.dy, b.dy) && at.dy <= math.max(a.dy, b.dy);
    if (inX && !inY) return 0;
    if (inY && !inX) return math.pi / 2;
    return (b.dx - a.dx).abs() >= (b.dy - a.dy).abs() ? 0 : math.pi / 2;
  }

  ({CadDimension dimension, bool isTrue})? _dimension(Offset at) {
    final d = newLinearDimension(
      c.newProps,
      p1: _v(_p1!),
      p2: _v(_p2!),
      at: _v(at),
      direction: _direction(at),
      textHeight: _look.textHeight,
      style: _style,
    );
    return d == null ? null : c.trueLength(d, _look.style);
  }

  @override
  void point(Offset p) {
    if (_p1 == null) {
      _p1 = p;
    } else if (_p2 == null) {
      if (p != _p1) _p2 = p;
    } else {
      if (_dimension(p) case final e?) {
        _look.add(c, e.dimension);
        if (!e.isTrue) {
          c.note(isLost(e.dimension) ? s.noteDimUnsure : s.noteDimAtAngle);
        }
      }
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    if (_p1 == null) return const [];
    if (_p2 == null) {
      return [CadLine(c.newProps, start: _v(_p1!), end: _v(cursor))];
    }
    return [?_dimension(cursor)?.dimension];
  }

  @override
  String? readout(Offset cursor) => null;
}

/// LEADER: the point an arrow is at, corners of its line, then the lines of
/// a note beside its end.
class LeaderCommand extends CadCommand {
  LeaderCommand(super.c);

  late final _style = _DimLook(c).sized;
  final _pts = <Offset>[];
  final _lines = <String>[];
  bool _splined = false, _writing = false;

  @override
  bool get atHeight => true;

  @override
  String get name => 'LEADER';

  @override
  String get prompt => _pts.isEmpty
      ? s.promptLeaderStart
      : !_writing
      ? _pts.length == 1
            ? s.promptNextPoint
            : s.promptLeaderNext
      : _lines.isEmpty
      ? s.promptLeaderText
      : s.promptMtextNext;

  @override
  Offset? get base => _writing ? null : _pts.lastOrNull;

  @override
  bool get acceptsText => _writing;

  @override
  List<String> get keywords => _pts.isEmpty || _writing
      ? const []
      : [_splined ? 'Lines' : 'Spline', 'Undo'];

  @override
  bool keyword(String k) {
    if (keywords.isEmpty) return false;
    switch (k) {
      case 'S' || 'L':
        _splined = k == 'S';
      case 'U':
        _pts.removeLast();
      default:
        return false;
    }
    return true;
  }

  @override
  void point(Offset p) {
    if (!_writing && p != _pts.lastOrNull) _pts.add(p);
  }

  @override
  void enter() {
    if (_pts.length < 2) {
      finish();
    } else {
      _writing = true;
    }
  }

  @override
  void text(String t) {
    if (t.isNotEmpty) {
      _lines.add(t);
      return;
    }
    final style = _style;
    c.addEntities(
      _make(_pts, _lines),
      label: s.entityLeader,
      define: CadDefinitions(
        dimStyles: [if (c.drawing.dimStyle(style.name) == null) style],
      ),
    );
    finish();
  }

  List<CadEntity> _make(List<Offset> points, List<String> lines) {
    final made = newLeader(
      c.newProps,
      points: [for (final p in points) _v(p)],
      style: _style,
      note: escapeMText(lines.join('\n')),
      splined: _splined,
    );
    return [?made?.leader, ?made?.note];
  }

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? const []
      : _writing
      ? _make(_pts, _lines.isEmpty ? [s.entityMText] : _lines)
      : _make([..._pts, cursor], const []);
}

/// A dimension command whose last pick places a dimension: [dimension]
/// gives it for the cursor there.
abstract class _PlacedDimensionCommand extends CadCommand {
  _PlacedDimensionCommand(super.c);

  late final _look = _DimLook(c);

  /// Whether everything but the place is known.
  bool get placing;

  CadDimension? dimension(Offset at);

  ({CadDimension dimension, bool isTrue})? _marked(Offset p) =>
      switch (dimension(p)) {
        null => null,
        final d when isAngle(d) => c.trueAngle(d),
        final d when d.kind != CadDimensionKind.ordinate => (
          dimension: c.trueRadius(d),
          isTrue: true,
        ),
        final d => (dimension: d, isTrue: true),
      };

  /// Adds the dimension at [p] and ends.
  void place(Offset p) {
    final e = _marked(p);
    if (e == null) return;
    _look.add(c, e.dimension);
    if (!e.isTrue) c.note(s.noteDimUnsure);
    finish();
  }

  @override
  bool get atHeight => true;

  @override
  List<CadEntity> preview(Offset cursor) =>
      placing ? [?_marked(cursor)?.dimension] : const [];

  @override
  String? readout(Offset cursor) => null;
}

/// DIMRADIUS and DIMDIAMETER: a circle, arc or polyline arc, then where the
/// text goes.
class RadialDimensionCommand extends _PlacedDimensionCommand {
  RadialDimensionCommand(super.c, {this.diameter = false});

  final bool diameter;
  CadArcCurve? _arc;

  @override
  String get name => diameter ? 'DIMDIAMETER' : 'DIMRADIUS';

  @override
  String get prompt => _arc == null ? s.promptDimArc : s.promptDimLocation;

  @override
  bool get picksObjects => _arc == null;

  @override
  bool get placing => _arc != null;

  @override
  CadDimension? dimension(Offset at) => newRadialDimension(
    c.newProps,
    center: CadVec3(_arc!.cx, _arc!.cy),
    radius: _arc!.r,
    at: _v(at),
    diameter: diameter,
    textHeight: _look.textHeight,
    style: _look.style,
  );

  @override
  void point(Offset p) {
    if (_arc != null) return place(p);
    final e = c.measuredAt(p);
    if (e == null) return;
    switch (curveAt(e, (p.dx, p.dy))) {
      case final CadArcCurve arc:
        _arc = arc;
      case _:
        c.note(s.noteDimArc);
    }
  }
}

/// DIMANGULAR: two lines, an arc, or a circle and a second point on it;
/// Enter instead takes a vertex and a point on each side. Then where the
/// arc of the dimension goes.
class AngularDimensionCommand extends _PlacedDimensionCommand {
  AngularDimensionCommand(super.c);

  /// The first line picked.
  CadSegment? _line;

  /// Giving points: the vertex, then one on each side.
  bool _byPoints = false;
  List<CadVec3> _sides = const [];

  @override
  String get name => 'DIMANGULAR';

  @override
  String get prompt => placing
      ? s.promptDimArcLocation
      : _byPoints
      ? switch (_sides.length) {
          0 => s.promptDimVertex,
          1 => s.promptDimAngleFirst,
          _ => s.promptDimAngleSecond,
        }
      : _line == null
      ? s.promptDimAngle
      : s.promptDimSecondLine;

  @override
  bool get picksObjects => !_byPoints && !placing;

  @override
  Offset? get base => _byPoints && !placing && _sides.isNotEmpty
      ? Offset(_sides.first.x, _sides.first.y)
      : null;

  @override
  bool get placing => _sides.length >= 3;

  @override
  CadDimension? dimension(Offset at) => newAngularDimension(
    c.newProps,
    sides: _sides,
    at: _v(at),
    textHeight: _look.textHeight,
    style: _look.style,
  );

  @override
  void enter() {
    if (_line == null && !_byPoints && !placing) {
      _byPoints = true;
    } else {
      finish();
    }
  }

  @override
  void point(Offset p) {
    if (placing) return place(p);
    if (_byPoints) {
      if (_sides.isEmpty || _v(p) != _sides.first) _sides = [..._sides, _v(p)];
      return;
    }
    final e = c.measuredAt(p);
    if (e == null) return;
    final first = _line;
    switch (curveAt(e, (p.dx, p.dy))) {
      case final CadArcCurve arc when first == null:
        final center = CadVec3(arc.cx, arc.cy);
        CadVec3 on(double a) =>
            center + CadVec3(math.cos(a), math.sin(a)) * arc.r;
        if (arc.full) {
          // From where it was picked to a second point.
          _byPoints = true;
          _sides = [center, on((p - Offset(arc.cx, arc.cy)).direction)];
        } else {
          _sides = [center, on(arc.start), on(arc.start + arc.sweep)];
        }
      case final CadSegment line:
        if (first == null) {
          _line = line;
          return;
        }
        final sides = [
          for (final l in [first, line]) ...[
            CadVec3(l.x0, l.y0),
            CadVec3(l.x1, l.y1),
          ],
        ];
        final u = sides[1] - sides[0], v = sides[3] - sides[2];
        if ((u.x * v.y - u.y * v.x).abs() <= 1e-9 * u.length * v.length) {
          c.note(s.noteDimParallel);
        } else {
          _sides = sides;
        }
      case _:
        c.note(first == null ? s.noteDimAngle : s.noteDimLine);
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) => placing || base == null
      ? super.preview(cursor)
      : [
          for (final q in [..._sides.skip(1), _v(cursor)])
            CadLine(c.newProps, start: _sides.first, end: q),
        ];
}

/// DIMORDINATE: a point, then the end of the leader, which going up or down
/// gives the point's X and sideways its Y, unless an option says which.
class OrdinateDimensionCommand extends _PlacedDimensionCommand {
  OrdinateDimensionCommand(super.c);

  Offset? _feature;
  bool? _alongX;

  @override
  String get name => 'DIMORDINATE';

  @override
  String get prompt =>
      _feature == null ? s.promptDimFeature : s.promptDimLeaderEnd;

  @override
  List<String> get keywords =>
      _feature == null ? const [] : const ['Xdatum', 'Ydatum'];

  @override
  Offset? get base => _feature;

  @override
  bool get placing => _feature != null;

  @override
  CadDimension? dimension(Offset at) => at == _feature
      ? null
      : newOrdinateDimension(
          c.newProps,
          datum: CadVec3.zero,
          feature: _v(_feature!),
          end: _v(at),
          alongX: _alongX,
          textHeight: _look.textHeight,
          style: _look.style,
        );

  @override
  bool keyword(String k) {
    if (_feature == null) return false;
    _alongX = k == 'X';
    return true;
  }

  @override
  void point(Offset p) {
    if (_feature == null) {
      _feature = p;
    } else {
      place(p);
    }
  }
}

/// DIMCONTINUE and DIMBASELINE: more dimensions from the last one in the
/// space, or from one that is picked, until Enter.
class NextDimensionCommand extends CadCommand {
  NextDimensionCommand(super.c, {this.baseline = false});

  final bool baseline;

  /// What to go on from, and whether from its first extension line; the
  /// ones before it are there for Undo.
  final _from = <(CadDimension, bool)>[];
  bool _selecting = false;

  @override
  bool get atHeight => true;

  @override
  String get name => baseline ? 'DIMBASELINE' : 'DIMCONTINUE';

  @override
  void started() {
    final picked = c.selection.length == 1 ? c.selection : const <CadEntity>[];
    final last = [...c.entities, ...picked].reversed
        .whereType<CadDimension>()
        .where(canContinueDimension)
        .firstOrNull;
    if (last == null) {
      c.note(s.noteDimNone);
      finish();
    } else {
      _from.add((last, false));
    }
  }

  @override
  String get prompt => _selecting ? s.promptDimSelect : s.promptDimSecond;

  @override
  List<String> get keywords =>
      _selecting ? const [] : ['Select', if (_from.length > 1) 'Undo'];

  @override
  bool get picksObjects => _selecting;

  @override
  bool keyword(String k) {
    if (k == 'S') {
      _selecting = true;
      return true;
    }
    // As in LINE, controller.undo() would cancel the command.
    c.session.undo();
    _from.removeLast();
    return true;
  }

  @override
  void enter() {
    if (_selecting) {
      _selecting = false;
    } else {
      finish();
    }
  }

  CadDimension? _next(Offset p) {
    final (from, first) = _from.last;
    final next = nextDimension(
      from,
      _v(p),
      baseline: baseline,
      fromFirst: first,
      props: c.newProps,
    );
    if (next != null && isAngle(next)) return c.trueAngle(next).dimension;
    if (next == null ||
        (c.layout == null || c.activeViewport != null) &&
            c.viewUnder(from) == null &&
            c.viewUnder(next) == null ||
        next.kind != CadDimensionKind.linear &&
            next.kind != CadDimensionKind.aligned) {
      return next;
    }
    // It can go from one viewport to another, or off them.
    final own = c.drawing.dimStyle(next.style.name) ?? const CadDimStyle('');
    final base = next.style.withValues({
      CadDimVar.lengthFactor: own.number(CadDimVar.lengthFactor),
    });
    final style = c.dimensionStyleFor(base, next.points[0], next.points[1]);
    final drawn = next.copyWith(style: style).redrawn();
    return drawn == null ? null : c.trueLength(drawn, base).dimension;
  }

  @override
  void point(Offset p) {
    if (_selecting) {
      final e = c.visibleEntityAt(p);
      if (e == null) return;
      if (e is! CadDimension || !canContinueDimension(e)) {
        c.note(s.noteDimContinue);
        return;
      }
      // The end nearer the pick; a baseline is the one that stays.
      _from
        ..clear()
        ..add((e, nearFirstExtension(e, _v(p)) != baseline));
      _selecting = false;
      return;
    }
    final e = _next(p);
    if (e == null) return;
    c.addEntities([c.attached(e)], label: s.commandDimension);
    _from.add((e, false));
  }

  @override
  List<CadEntity> preview(Offset cursor) =>
      _selecting || _from.isEmpty ? const [] : [?_next(cursor)];

  @override
  String? readout(Offset cursor) => null;
}

/// HATCH: click inside an area to fill it with the current pattern (Solid,
/// Lines or Cross; typed at any point), leaving out the shapes in it, and
/// again for another; Enter ends. With the Object option, or when something
/// is selected already, it fills the selected objects instead.
class HatchCommand extends _SelectionCommand {
  HatchCommand(super.c);

  /// Filling objects. It always asks, so the pattern can be chosen first.
  late bool _object = c.selection.isNotEmpty;

  /// Kept from one click to the next, as long as the drawing is the same.
  CadRegionFinder? _finder;

  /// What [_finder] looked at, as it refers to them by their place.
  List<CadEntity> _finderEntities = const [];
  int? _finderVersion;

  String? _result;
  List<CadGap> _gaps = const [];

  @override
  String get name => 'HATCH';

  @override
  bool get selecting => _object;

  @override
  bool get picksInside => !_object;

  @override
  String get prompt {
    final pattern = hatchPatternLabel(c.hatchPattern, s);
    return _object
        ? c.selectionPrompt ?? s.promptHatchSelect(pattern)
        : s.promptHatchPick(pattern);
  }

  @override
  String get selectedPrompt => '';

  @override
  String? get result => _result;

  @override
  List<String> get keywords => [
    'Solid',
    'Lines',
    'Cross',
    if (!_object) 'Object',
  ];

  @override
  bool keyword(String k) {
    if (k == 'O' && !_object) {
      _object = true;
      _result = null;
      _gaps = const [];
      return true;
    }
    c.hatchPattern = switch (k) {
      'S' => CadHatchPattern.solid,
      'L' => CadHatchPattern.lines,
      'C' => CadHatchPattern.cross,
      _ => c.hatchPattern,
    };
    return const {'S', 'L', 'C'}.contains(k);
  }

  // Waits for Enter even when objects are selected.
  @override
  void started() {}

  @override
  void enter() {
    if (_object && c.selection.isNotEmpty) _begin();
    finish();
  }

  @override
  void point(Offset p) {
    if (_finderVersion != c.contentVersion) {
      _finderEntities = [...c.shownEntities];
      _finder = CadRegionFinder(
        _finderEntities,
        c.drawing,
        include: c.isLayerVisible,
      );
      _finderVersion = c.contentVersion;
    }
    final finder = _finder!;
    final region = finder.at(p.dx, p.dy);
    // A gap much smaller than the area was likely meant to be closed, when
    // the click fills something larger around it.
    _gaps = region == null
        ? finder.gapsAround(p.dx, p.dy)
        : finder.gapsAround(p.dx, p.dy, share: 0.01);
    _result = null;
    if (region != null) {
      final e = _fill(finder, region, _finderEntities, _v(p));
      c.addEntities([e], label: s.commandHatch, behind: e.boundary);
      // The hatch bounds nothing, so it needn't be looked at again.
      _finderVersion = c.contentVersion;
    }
    if (_gaps.isNotEmpty) {
      final g = _gaps.first;
      c.note(
        _result = s.noteHatchGap(
          _gaps.length,
          c.formatMeasurement(g.length),
          '${c.formatCoordinate((g.x0 + g.x1) / 2)}, '
          '${c.formatCoordinate((g.y0 + g.y1) / 2)}',
        ),
      );
    } else if (region == null) {
      c.note(_result = s.noteHatchNoArea);
    }
  }

  CadHatch _fill(
    CadRegionFinder finder,
    CadRegion r,
    List<CadEntity> entities,
    CadVec3 seed,
  ) {
    final link = finder.linkOf(r, entities);
    return hatchFor(
      c.newProps,
      r.outer,
      c.hatchPattern,
      c.textHeight,
      holes: r.holes,
      boundary: link.boundary,
      loopSources: link.loopSources,
      seed: seed,
    );
  }

  @override
  void begin() {
    final es = c.selection;
    final finder = CadRegionFinder(es, c.drawing);
    final made = [
      for (final r in finder.filled())
        _fill(finder, r, es, CadVec3(r.interior.$1, r.interior.$2)),
    ];
    if (made.isEmpty) {
      c.note(s.noteHatchNeedsClosed);
    } else {
      c.clearSelection();
      c.addEntities(
        made,
        label: s.commandHatch,
        behind: [for (final e in made) ...e.boundary],
      );
    }
  }

  /// Rings and bridges the gaps found.
  @override
  List<CadEntity> preview(Offset cursor) {
    final px = 1 / math.max(c.scale, 1e-12);
    return [
      for (final g in _gaps) ...[
        CadLine(
          c.newProps,
          start: CadVec3(g.x0, g.y0),
          end: CadVec3(g.x1, g.y1),
        ),
        // Three close together make one that is easy to see.
        for (final r in const [10, 11, 12])
          CadCircle(
            c.newProps,
            center: CadVec3((g.x0 + g.x1) / 2, (g.y0 + g.y1) / 2),
            radius: g.length / 2 + r * px,
          ),
      ],
    ];
  }
}

/// STRETCH: a crossing window (two corners), then a base point and a
/// second point. Points inside the window move; objects wholly inside
/// move.
class StretchCommand extends CadCommand {
  StretchCommand(super.c);

  Offset? _a, _b, _from;

  @override
  String get name => 'STRETCH';

  @override
  String get prompt => _a == null
      ? s.promptStretchFirst
      : _b == null
      ? s.promptStretchOpposite
      : _from == null
      ? s.promptBasePoint
      : s.promptSecondPoint;

  @override
  Offset? get base => _b == null ? null : _from;

  @override
  bool get picksObjects => _b == null;

  List<CadEntity> get _targets => c.entitiesInBox(_a!, _b!, crossing: true);

  /// Other programs want Enter once the objects are chosen, so one before
  /// the base point doesn't give up.
  @override
  void enter() {
    if (_b == null || _from != null) finish();
  }

  @override
  void point(Offset p) {
    if (_a == null) {
      _a = p;
    } else if (_b == null) {
      _b = p;
      c.select(_targets);
      c.rememberSelection();
    } else if (_from == null) {
      _from = p;
    } else {
      final d = p - _from!;
      final changes = <CadEntity, CadEntity>{};
      for (final e in _targets) {
        final n = stretchEntity(e, _a!.dx, _a!.dy, _b!.dx, _b!.dy, d.dx, d.dy);
        if (n != null) changes[e] = n;
      }
      c.replaceEntities(changes, label: s.commandStretch);
      finish();
    }
  }

  @override
  List<CadEntity> preview(Offset cursor) {
    final a = _a;
    if (a == null) return const [];
    if (_b == null) {
      return [
        CadPolyline(
          c.newProps,
          vertices: [
            CadPolylineVertex(a.dx, a.dy),
            CadPolylineVertex(cursor.dx, a.dy),
            CadPolylineVertex(cursor.dx, cursor.dy),
            CadPolylineVertex(a.dx, cursor.dy),
          ],
          closed: true,
        ),
      ];
    }
    final from = _from;
    if (from == null) return const [];
    final d = cursor - from;
    return [
      for (final e in _targets)
        ?stretchEntity(e, a.dx, a.dy, _b!.dx, _b!.dy, d.dx, d.dy),
    ];
  }
}

// --- choosing what shows ---

/// SELECTSIMILAR: objects of the same type as those picked, with the same
/// layer and name, or whatever Settings says.
class SelectSimilarCommand extends _SelectionCommand {
  SelectSimilarCommand(super.c);

  static const _properties = {
    'Layer': CadSimilar.layer,
    'Color': CadSimilar.color,
    'lineType': CadSimilar.linetype,
    'lineWeight': CadSimilar.lineweight,
    'Name': CadSimilar.name,
  };

  bool _settings = false;

  @override
  String get name => 'SELECTSIMILAR';

  @override
  bool get selecting => super.selecting && !_settings;

  @override
  String get prompt => _settings
      ? s.promptSimilarBy(
          c.similarBy.isEmpty
              ? '-'
              : [
                  for (final MapEntry(:key, :value) in _properties.entries)
                    if (c.similarBy.contains(value)) keywordLabel(key, s),
                ].join(', '),
        )
      : super.prompt;

  @override
  String get selectedPrompt => '';

  @override
  List<String> get keywords =>
      _settings ? [..._properties.keys, 'eXit'] : const ['Settings'];

  @override
  bool keyword(String k) {
    if (!_settings) return _settings = k == 'S';
    if (k == 'X') {
      _settings = false;
      return true;
    }
    for (final MapEntry(:key, :value) in _properties.entries) {
      if (keyFor(key) != k) continue;
      c.similarBy = c.similarBy.contains(value)
          ? ({...c.similarBy}..remove(value))
          : {...c.similarBy, value};
      return true;
    }
    return false;
  }

  @override
  void enter() {
    if (_settings) {
      _settings = false;
    } else {
      super.enter();
    }
  }

  @override
  void begin() {
    c.selectSimilar(c.selection);
    finish();
  }
}

/// HIDEOBJECTS and ISOLATEOBJECTS.
class HideCommand extends _SelectionCommand {
  HideCommand(super.c, {this.isolate = false});

  final bool isolate;

  @override
  String get name => isolate ? 'ISOLATEOBJECTS' : 'HIDEOBJECTS';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final picked = c.selection;
    isolate ? c.isolateObjects(picked) : c.hideObjects(picked);
    c.clearSelection();
    finish();
  }
}

/// UNISOLATEOBJECTS.
class ShowHiddenCommand extends CadCommand {
  ShowHiddenCommand(super.c);

  @override
  String get name => 'UNISOLATEOBJECTS';

  @override
  String get prompt => '';

  @override
  void started() {
    if (!c.showHiddenObjects()) c.note(s.noteNothingHidden);
    finish();
  }
}

/// LAYISO: turns off, or locks, every layer but those of the objects
/// picked.
class LayerIsolateCommand extends _SelectionCommand {
  LayerIsolateCommand(super.c);

  bool _settings = false;

  @override
  String get name => 'LAYISO';

  @override
  bool get selecting => super.selecting && !_settings;

  @override
  String get prompt => _settings ? s.promptLayisoOthers : super.prompt;

  @override
  String get selectedPrompt => '';

  @override
  List<String> get keywords =>
      _settings ? const ['Off', 'Lock'] : const ['Settings'];

  @override
  bool keyword(String k) {
    if (!_settings) return _settings = k == 'S';
    c.isolateByLocking = k == 'L';
    _settings = false;
    return true;
  }

  @override
  void enter() {
    if (_settings) {
      _settings = false;
    } else {
      super.enter();
    }
  }

  @override
  void begin() {
    final picked = c.selection;
    c.clearSelection();
    c.isolateLayers(picked);
    finish();
  }
}

/// LAYUNISO.
class LayerRestoreCommand extends CadCommand {
  LayerRestoreCommand(super.c);

  @override
  String get name => 'LAYUNISO';

  @override
  String get prompt => '';

  @override
  void started() {
    if (!c.restoreIsolatedLayers()) c.note(s.noteNoIsolatedLayers);
    finish();
  }
}

/// The commands that do something to the layers of the objects picked:
/// LAYOFF, LAYFRZ and LAYLCK, and LAYCUR, which moves the objects to the
/// current layer.
class PickedLayersCommand extends _SelectionCommand {
  PickedLayersCommand(super.c, this.name);

  @override
  final String name;

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final picked = c.selection;
    final layers = {for (final e in picked) e.props.layer};
    switch (name) {
      case 'LAYOFF':
        c.setLayersVisible(layers, false);
      case 'LAYFRZ':
        if (!c.freezeLayers(layers)) c.note(s.noteCurrentLayerNotFrozen);
      case 'LAYLCK':
        c.lockLayers(layers);
        c.clearSelection();
      case 'LAYCUR':
        final to = c.currentLayer;
        c.session.change(
          c.entities,
          replace: {
            for (final e in picked)
              if (e.props.layer != to)
                e: withProps(e, e.props.copyWith(layer: to)),
          },
          label: s.commandToCurrentLayer,
        );
        c.note(s.noteCurrentLayer(to));
    }
    finish();
  }
}

/// LAYMCUR and LAYULK: a click on an object makes its layer the current one,
/// or unlocks it. Anything seen can be clicked, on a locked layer too.
class LayerOfObjectCommand extends CadCommand {
  LayerOfObjectCommand(super.c, this.name);

  @override
  final String name;

  @override
  String get prompt => s.promptLayerObject;

  @override
  bool get picksObjects => true;

  @override
  void started() {
    // What is selected isn't on a locked layer.
    if (name == 'LAYMCUR' && c.selection.length == 1) {
      _take(c.selection.single);
    }
  }

  @override
  void point(Offset p) {
    final e = c.visibleEntityAt(p);
    if (e != null) _take(e);
  }

  void _take(CadEntity e) {
    final layer = e.props.layer;
    if (name == 'LAYMCUR') {
      c.currentLayer = c.drawing.layer(layer)?.name ?? layer;
      c.note(s.noteCurrentLayer(c.currentLayer));
    } else if (c.isLayerLocked(layer)) {
      c.setLayerLocked(layer, false);
    }
    finish();
  }
}

/// LAYON and LAYTHW, which take every layer.
class AllLayersCommand extends CadCommand {
  AllLayersCommand(super.c, this.name);

  @override
  final String name;

  @override
  String get prompt => '';

  @override
  void started() {
    final any = name == 'LAYON' ? c.turnOnAllLayers() : c.thawAllLayers();
    if (!any) c.note(s.noteNoIsolatedLayers);
    finish();
  }
}

/// Editing by a grip that was clicked: the next point is where it goes.
/// Base measures from another point, and Copy leaves the object and adds
/// changed copies until Enter.
class GripCommand extends CadCommand {
  GripCommand(super.c, this.entity, this.grip) : _base = Offset(grip.x, grip.y);

  final CadEntity entity;
  final CadGrip grip;

  Offset _base;
  bool _askBase = false;
  bool _copy = false;
  int _copies = 0;

  /// Whether nothing has been done with the grip yet.
  bool get untouched => !_askBase && !_copy && _base == _at;

  Offset get _at => Offset(grip.x, grip.y);

  @override
  String get name => 'GRIP_STRETCH';

  @override
  String get prompt => _askBase ? s.promptBasePoint : s.promptStretchPoint;

  @override
  List<String> get keywords => _askBase
      ? const []
      : ['Base', if (!_copy) 'Copy', if (_copies > 0) 'Undo', 'eXit'];

  @override
  Offset? get base => _askBase ? null : _base;

  CadEntity _moved(Offset p) {
    final to = _at + (p - _base);
    return c.withGripAt(entity, grip, to);
  }

  void _apply(CadEntity e) {
    if (_copy) {
      c.addEntities([e], label: s.commandCopy);
      _copies++;
    } else {
      c.replaceEntity(entity, e, label: s.undoGripEdit);
      finish();
    }
  }

  @override
  void point(Offset p) {
    if (_askBase) {
      _base = p;
      _askBase = false;
    } else if (p != _base) {
      _apply(_moved(p));
    } else if (!_copy) {
      finish();
    }
  }

  /// The centre of the circle or arc whose radius the grip changes.
  Offset? get _center {
    if (grip.kind != CadGripKind.radius) return null;
    final g = gripsOf(entity).first;
    return Offset(g.x, g.y);
  }

  /// A number is the new radius where the grip changes one, else how far to
  /// go towards the cursor.
  @override
  bool value(double v) {
    final center = _center;
    if (_askBase || center == null) return super.value(v);
    final d = _at - center;
    if (v <= 0 || d.distance == 0) return false;
    final to = center + d / d.distance * v;
    _apply(c.withGripAt(entity, grip, to));
    return true;
  }

  @override
  bool keyword(String k) {
    if (_askBase) return false;
    switch (k) {
      case 'B':
        _askBase = true;
      case 'C':
        _copy = true;
      case 'U' when _copies > 0:
        // Keeps the command, which controller.undo() would cancel.
        c.session.undo();
        _copies--;
      case 'X':
        finish();
      default:
        return false;
    }
    return true;
  }

  @override
  List<CadEntity> preview(Offset cursor) => _askBase
      ? const []
      : [
          _moved(cursor),
          CadLine(c.newProps, start: _v(_base), end: _v(cursor)),
        ];

  @override
  String? readout(Offset cursor) {
    final center = _center;
    if (_askBase || center == null) return super.readout(cursor);
    return 'R ${c.formatLength((_at + (cursor - _base) - center).distance)}';
  }
}

/// MATCHPROP: pick a source object, then objects to give its layer,
/// colour, linetype and lineweight.
class MatchPropCommand extends CadCommand {
  MatchPropCommand(super.c);

  CadEntity? _source;

  @override
  String get name => 'MATCHPROP';

  @override
  String get prompt =>
      _source == null ? s.promptMatchSource : s.promptMatchDestination;

  @override
  bool get picksObjects => true;

  @override
  void point(Offset p) {
    final e = c.entityAt(p);
    if (e == null) return;
    final source = _source;
    if (source == null) {
      _source = e;
      return;
    }
    final src = source.props;
    c.replaceEntity(
      e,
      withProps(
        source is CadViewport && e is CadViewport
            ? matchViewport(e, source)
            : e,
        e.props.copyWith(
          layer: src.layer,
          color: src.color,
          linetype: src.linetype,
          linetypeScale: src.linetypeScale,
          lineweight: src.lineweight,
        ),
      ),
      label: s.commandMatchProperties,
    );
  }
}

/// JOIN: connected lines, arcs and open polylines become one polyline.
class JoinCommand extends _SelectionCommand {
  JoinCommand(super.c);

  @override
  String get name => 'JOIN';

  @override
  String get selectedPrompt => '';

  @override
  void begin() {
    final selected = c.selection.length;
    final r = joinEntities(c.selection);
    if (r == null) {
      c.note(s.noteNothingJoins);
    } else {
      final (pl, used) = r;
      c.clearSelection();
      c.session.change(
        c.entities,
        replace: {used.first: pl},
        remove: used.skip(1),
        label: s.commandJoin,
      );
      c.select([pl]);
      if (used.length < selected) {
        c.note(s.noteJoined(used.length));
      }
    }
    finish();
  }
}

/// AREA: corner points, or closed objects with the Object option. Each
/// result goes in the history and stays by the cursor, and the next area
/// can follow; Enter ends.
class AreaCommand extends CadCommand {
  AreaCommand(super.c);

  final _pts = <Offset>[];
  bool _object = false;

  /// Objects measured, each counted once in the total.
  final _measured = Map<CadEntity, double>.identity();

  /// What the last result says, and its outline.
  String? _result;
  List<CadEntity> _shape = const [];

  @override
  String get name => 'AREA';

  @override
  String get prompt => _object
      ? s.promptAreaObject
      : _pts.isEmpty
      ? s.promptFirstPoint
      : s.promptNextPoint;

  @override
  String? get result => _result;

  @override
  List<String> get keywords => [
    if (_pts.length >= 3) 'Close',
    if (_pts.isNotEmpty) 'Undo' else if (!_object) 'Object',
  ];

  @override
  Offset? get base => _pts.isEmpty ? null : _pts.last;

  @override
  bool get picksObjects => _object;

  @override
  void point(Offset p) {
    if (!_object) {
      _result = null;
      _shape = const [];
      _pts.add(p);
      return;
    }
    final e = c.visibleEntityAt(p);
    if (e == null) return;
    final a = areaOf(e);
    if (a == null) {
      _shape = const [];
      c.note(_result = s.noteAreaNotClosed);
      return;
    }
    _measured[e] = a.area;
    _shape = [e];
    _report(a);
    if (_measured.length > 1) {
      final total = s.noteAreaTotal(
        c.formatArea(_measured.values.reduce((a, b) => a + b)),
      );
      _result = '$_result\n$total';
      c.note(total);
    }
  }

  void _report(CadArea a) => c.note(
    _result = s.noteArea(
      c.formatArea(a.area),
      c.formatMeasurement(a.perimeter),
    ),
  );

  static CadArea _areaOf(List<Offset> pts) =>
      polygonArea([for (final p in pts) (p.dx, p.dy)]);

  CadPolyline _outline(List<Offset> pts) => CadPolyline(
    c.newProps,
    vertices: [for (final p in pts) CadPolylineVertex(p.dx, p.dy)],
    closed: true,
  );

  void _close() {
    _shape = [_outline(_pts)];
    _report(_areaOf(_pts));
    _pts.clear();
  }

  @override
  bool keyword(String k) {
    if (k == 'O' && _pts.isEmpty && !_object) {
      _object = true;
      _result = null;
      _shape = const [];
      return true;
    }
    if (k == 'C' && _pts.length >= 3) {
      _close();
      return true;
    }
    if (k == 'U' && _pts.isNotEmpty) {
      _pts.removeLast();
      return true;
    }
    return false;
  }

  @override
  void enter() => _pts.length >= 3 ? _close() : finish();

  @override
  List<CadEntity> preview(Offset cursor) => _pts.isEmpty
      ? _shape
      : [
          _outline([..._pts, cursor]),
        ];

  @override
  String? readout(Offset cursor) => _pts.length < 2
      ? super.readout(cursor)
      : c.formatArea(_areaOf([..._pts, cursor]).area);
}
