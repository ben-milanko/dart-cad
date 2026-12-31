import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../l10n/dart_cad_viewer_localizations.dart';
import 'cad_commands.dart';
import 'cad_diagnostics.dart';
import 'cad_document.dart';
import 'cad_find.dart';
import 'cad_handles.dart';
import 'cad_images.dart';
import 'cad_l10n.dart';
import 'cad_ghost.dart';
import 'cad_highlight.dart';
import 'cad_lens.dart';
import 'cad_measure.dart';
import 'cad_scan_compare.dart';
import 'cad_scans.dart' show surfaceOf;
import 'sums.dart';
import 'view_dimensions.dart';
import 'view_keeper.dart';

/// Which space of the drawing is shown.
sealed class CadSpace {
  const CadSpace();
}

class CadModelSpace extends CadSpace {
  const CadModelSpace();
  @override
  bool operator ==(Object other) => other is CadModelSpace;
  @override
  int get hashCode => 0;
  @override
  String toString() => 'Model';
}

class CadLayoutSpace extends CadSpace {
  const CadLayoutSpace(this.layout);
  final CadLayout layout;
  @override
  bool operator ==(Object other) =>
      other is CadLayoutSpace && other.layout.block == layout.block;
  @override
  int get hashCode => layout.block.hashCode;
  @override
  String toString() => layout.name;
}

/// The contents of a block, for editing. Changes show wherever the block is
/// placed.
class CadBlockSpace extends CadSpace {
  const CadBlockSpace(this.name);
  final String name;
  @override
  bool operator ==(Object other) =>
      other is CadBlockSpace && other.name.toUpperCase() == name.toUpperCase();
  @override
  int get hashCode => name.toUpperCase().hashCode;
  @override
  String toString() => name;
}

/// What a primary drag or tap does in a [CadView].
enum CadTool {
  /// Click selects, a mouse drag selects with a window (left to right) or
  /// crossing (right to left); touch drags pan. Grips on the selection
  /// can be dragged.
  select,

  /// Drag pans; double-tap zooms to extents.
  pan,

  /// Drag a box to zoom to it; returns to [pan] afterwards.
  zoomWindow,

  /// Tap two points (snapping to vertices) to measure between them.
  measure,
}

/// What SELECTSIMILAR compares, besides the type of object.
enum CadSimilar { layer, color, linetype, lineweight, name }

/// How the next points select. Each ends back at [auto].
enum _Pick {
  /// An object, or a corner of a window or crossing where there is none.
  auto,

  /// Two corners: left to right is a window, right to left a crossing.
  box,
  window,
  crossing,

  /// Points of an open line, or of a polygon, up to Enter.
  fence,
  windowPolygon,
  crossingPolygon;

  bool get isPath => index >= fence.index;
}

/// Where the pointer is over a [CadView], in drawing coordinates.
@immutable
class CadPointer {
  const CadPointer(
    this.world, {
    this.snap,
    this.snapMode,
    this.ortho,
    this.hover,
    this.grip,
    this.polarAngle,
    this.tracks = const [],
    this.screen,
    this.mark,
    this.height = 0,
    this.spot,
    this.aim,
    this.held,
    this.handle,
  });

  /// What a click measures, when measuring in space.
  final CadMeasureSpot? spot;

  /// The point a click gives a command that picks surfaces.
  final CadVec3? aim;

  /// The handle on the selection under the pointer.
  final CadHandle? handle;

  /// Where a click would land when the command keeps it to a line or a
  /// plane (see [CadHold]); [snap] then says how far along that.
  final Offset? held;

  /// Where the pointer is on the screen, when the drawing is turned in
  /// space; then [world] is only what is under it at some height.
  final Offset? screen;

  /// Where [snap] is on the screen, when the drawing is turned in space.
  final Offset? mark;

  /// How high [point] is.
  final double height;

  /// The tracking lines [ortho] lies on: one, or two where they cross.
  final List<CadTrack> tracks;

  /// Polar tracking angle (radians) [ortho] lies on, when it came from
  /// polar tracking rather than ortho.
  final double? polarAngle;

  /// Drawing coordinates under the pointer.
  final Offset world;

  /// The point the pointer snaps to, if any.
  final Offset? snap;

  /// Which object snap found [snap]; null for a plain vertex snap.
  final CadOsnapMode? snapMode;

  /// [world] constrained horizontal or vertical from the command's base
  /// point, when ortho is on and nothing snapped.
  final Offset? ortho;

  /// The entity under the pointer (rollover highlight), when selecting.
  final CadEntity? hover;

  /// The grip under the pointer, if any.
  final (CadEntity, CadGrip)? grip;

  /// Where a click would land: the snap, else the ortho point, else
  /// [world].
  Offset get point => held ?? snap ?? ortho ?? world;

  /// [point] in space.
  CadVec3 get inSpace => CadVec3(point.dx, point.dy, height);
}

/// A level or upright line through [from], a point that was snapped to
/// before, towards the pointer.
typedef CadTrack = ({Offset from, Offset direction});

/// How points are found while drawing, and how the drawing is shown: what a
/// person sets once, for every drawing. See [CadViewController.aids].
@immutable
class CadAids {
  /// What a drawing's model and its sheets lie on until someone chooses.
  static const modelColorAtFirst = 0x1E2127, sheetColorAtFirst = 0xFFFFFF;

  const CadAids({
    this.osnap = true,
    this.osnapModes = CadOsnapMode.defaults,
    this.track = true,
    this.ortho = false,
    this.polar = true,
    this.polarStep = 45,
    this.grid = true,
    this.sheetGrid = false,
    this.gridSnap = false,
    this.lineweights = true,
    this.modelColor = modelColorAtFirst,
    this.sheetColor = sheetColorAtFirst,
  });

  /// Reads what [toJson] made. What is missing or unreadable is as it is at
  /// first.
  factory CadAids.fromJson(Object? json) {
    const first = CadAids();
    if (json is! Map) return first;
    bool on(String key, bool first) => switch (json[key]) {
      final bool b => b,
      _ => first,
    };
    int color(String key, int first) => switch (json[key]) {
      final int c when c >= 0 && c <= 0xFFFFFF => c,
      _ => first,
    };
    final modes = json['osnapModes'], step = json['polarStep'];
    return CadAids(
      osnap: on('osnap', first.osnap),
      osnapModes: modes is List
          ? {
              for (final m in CadOsnapMode.values)
                if (modes.contains(m.name)) m,
            }
          : first.osnapModes,
      track: on('track', first.track),
      ortho: on('ortho', first.ortho),
      polar: on('polar', first.polar),
      polarStep: step is num && step > 0 && step <= 90
          ? step.toDouble()
          : first.polarStep,
      grid: on('grid', first.grid),
      sheetGrid: on('sheetGrid', first.sheetGrid),
      gridSnap: on('gridSnap', first.gridSnap),
      lineweights: on('lineweights', first.lineweights),
      // Before there were colours, everything was dark or white.
      modelColor: color(
        'modelColor',
        on('darkBackground', true) ? first.modelColor : 0xFFFFFF,
      ),
      sheetColor: color('sheetColor', first.sheetColor),
    );
  }

  final bool osnap, track, ortho, polar, gridSnap;

  /// In the model, and on sheets.
  final bool grid, sheetGrid;
  final bool lineweights;

  /// The backgrounds of the model and of the paper of a sheet, 0xRRGGBB.
  final int modelColor, sheetColor;
  final Set<CadOsnapMode> osnapModes;

  /// In degrees.
  final double polarStep;

  Map<String, Object> toJson() => {
    'osnap': osnap,
    'osnapModes': [for (final m in osnapModes) m.name],
    'track': track,
    'ortho': ortho,
    'polar': polar,
    'polarStep': polarStep,
    'grid': grid,
    'sheetGrid': sheetGrid,
    'gridSnap': gridSnap,
    'lineweights': lineweights,
    'modelColor': modelColor,
    'sheetColor': sheetColor,
  };

  @override
  bool operator ==(Object other) =>
      other is CadAids &&
      other.osnap == osnap &&
      setEquals(other.osnapModes, osnapModes) &&
      other.track == track &&
      other.ortho == ortho &&
      other.polar == polar &&
      (other.polarStep - polarStep).abs() < 1e-9 &&
      other.grid == grid &&
      other.sheetGrid == sheetGrid &&
      other.gridSnap == gridSnap &&
      other.lineweights == lineweights &&
      other.modelColor == modelColor &&
      other.sheetColor == sheetColor;

  @override
  int get hashCode => Object.hash(
    osnap,
    Object.hashAllUnordered(osnapModes),
    track,
    ortho,
    polar,
    grid,
    sheetGrid,
    gridSnap,
    lineweights,
    modelColor,
    sheetColor,
  );
}

class _Changes extends ChangeNotifier {
  void tell() => notifyListeners();
}

/// State of a [CadView]: the drawing, visible space, layer visibility and
/// the view transform.
///
/// The view maps WCS to the widget: `screen = (wcs - center) * scale`, with
/// Y flipped so +Y is up.
class CadViewController extends ChangeNotifier {
  CadViewController(
    this.drawing, {
    bool darkBackground = true,
    this.editable = true,
    DartCadViewerLocalizations? strings,
    CadEditSession? session,
  }) : assert(session == null || identical(session.drawing, drawing)),
       strings = strings ?? cadEnglish,
       _session = session ?? CadEditSession(drawing),
       _modelColor = darkBackground ? CadAids.modelColorAtFirst : 0xFFFFFF,
       _tool = editable ? CadTool.select : CadTool.pan {
    final initial = drawing.initialLayout;
    if (initial != null) {
      for (final s in spaces) {
        if (s is CadLayoutSpace && s.layout.name == initial) _space = s;
      }
    }
    _rebuild();
    if (drawing.images.isNotEmpty) _decodeImages(drawing.images);
    _session
      ..followPoint = _followPoint
      ..addListener(_edited);
    if (editable) {
      _keeper = ViewKeeper.of(_session, _followPoint);
      _xrefs = XrefKeeper.of(_session);
    }
  }

  ViewKeeper? _keeper;

  /// What the files that the drawing references hold; null when it can't be
  /// edited.
  XrefKeeper? get xrefs => _xrefs;
  XrefKeeper? _xrefs;

  /// Loads the xrefs with these names again. The host app sets it, as it
  /// knows where the files are.
  void Function(List<String> names)? reloadXrefs;

  /// Attaches [block], an xref whose file holds [contents], and shows it as
  /// [insert] in the space on screen.
  void attachXref(CadBlock block, XrefContents contents, CadInsert insert) {
    if (contents.images.isNotEmpty) addImages(contents.images);
    _xrefs?.attach(
      entities,
      block,
      contents,
      inserts: [insert],
      label: strings.commandXattach,
    );
    select([insert]);
  }

  /// Shows what was [read] from the files of the xrefs it has by name.
  void showXrefs(Map<String, XrefContents> read) {
    for (final r in read.values) {
      if (r.images.isNotEmpty) addImages(r.images);
    }
    _xrefs?.reload(read, label: strings.keywordReload);
  }

  /// Has the xref [name] show the file saved as [path], which holds
  /// [contents].
  void linkXref(String name, String path, XrefContents contents) {
    if (contents.images.isNotEmpty) addImages(contents.images);
    _xrefs?.setPath(name, path, contents, label: strings.commandXref);
  }

  void detachXref(String name) =>
      _xrefs?.detach(name, label: strings.keywordDetach);

  /// Makes the xref [name] a block of the drawing. False when what it shows
  /// wasn't read.
  bool bindXref(String name) =>
      _xrefs?.bind(name, designs: partDesigns, label: strings.keywordBind) ??
      false;

  /// Done when the 2D views of 3D parts show those as they are. Large ones
  /// are drawn again in the background, so wait for it before writing or
  /// plotting the drawing.
  Future<void> get viewsDrawn => _keeper?.done ?? Future.value();

  /// Where a point of a part is after a change of it.
  static CadVec3? _followPoint(CadBlock was, CadBlock now, CadVec3 p) {
    // Every dimension on the part asks.
    var known = _followers[now];
    if (known == null || !identical(known.$1, was)) {
      final a = drawnEdges(_asOurs(was, now)), b = drawnEdges(now);
      _followers[now] = known = (
        was,
        a == null || b == null ? null : EdgeFollower(a, b),
      );
    }
    return known.$2 == null ? followInBlock(was, now, p) : known.$2!.follow(p);
  }

  /// [was], a solid of another program, as this app draws it, when [now] is
  /// it as a part of ours: the edges of both are alike then.
  static CadBlock _asOurs(CadBlock was, CadBlock now) {
    if (!was.hasSurfaces || was.source != null) return was;
    final part = PartSource.decode(now.source);
    if (part == null) return was;
    try {
      return recognizeBlock(was, part.units).$1.block(was.name) ?? was;
    } on SheetMetalException {
      return was;
    }
  }

  static final _followers = Expando<(CadBlock, EdgeFollower?)>();

  final CadDrawing drawing;

  /// Tells of the same changes as this controller, but for where the view
  /// is: it keeps quiet while that pans and zooms, which is for every frame.
  /// Panels, menus and buttons listen to this.
  Listenable get changes => _changes;
  final _changes = _Changes();

  @override
  void notifyListeners() {
    _changes.tell();
    super.notifyListeners();
  }

  /// [notifyListeners] when only the view moved.
  void _viewMoved() => super.notifyListeners();

  /// The drawing's pictures by file; null while one is being decoded. A
  /// file that can't be decoded isn't listed.
  Map<String, ui.Image?> get images => _images;
  late final Map<String, ui.Image?> _images = {
    for (final file in drawing.images.keys) file: null,
  };
  late final _knownImages = {...drawing.images.keys};
  bool _disposed = false;

  /// Adds picture files, by lower-case name, for images added after this.
  void addImages(Map<String, Uint8List> files) {
    final added = {
      for (final MapEntry(:key, :value) in files.entries)
        if (!drawing.images.containsKey(key)) key: value,
    };
    if (added.isEmpty) return;
    drawing.images.addAll(added);
    _knownImages.addAll(added.keys);
    _images.addAll({for (final file in added.keys) file: null});
    _decodeImages(added);
  }

  Future<void> _decodeImages(Map<String, Uint8List> files) async {
    await decodeCadImages(files, (file, image) {
      if (_disposed) {
        image?.dispose();
        return false;
      }
      if (image == null) {
        _images.remove(file);
        drawing.diagnostics.add(
          CadDiagnostic(
            CadDiagnosticLevel.info,
            'image $file not drawn: not a picture this device can read',
          ),
        );
      } else {
        _images[file] = image;
      }
      _contentVersion++;
      _visualVersion++;
      notifyListeners();
      return true;
    });
  }

  /// Language of command prompts, the command history and Undo labels:
  /// English until a [CadView] sets the ambient locale's strings (it does
  /// so whenever its dependencies change, without notifying: prompts are
  /// read when widgets build).
  DartCadViewerLocalizations strings;

  /// Whether selection and edit commands are offered.
  final bool editable;

  CadSpace _space = const CadModelSpace();
  CadSpace get space => _space;
  set space(CadSpace value) {
    if (value == _space) {
      leaveViewport();
      return;
    }
    if (value is! CadBlockSpace) _outside.clear();
    _space = value;
    _inside = null;
    _cancelCommand();
    _selection = [];
    _rebuild();
    _fitPending = true;
    notifyListeners();
  }

  /// What was shown before each block that was opened from it: the space, the
  /// viewport being worked in, and the centre and scale of the view.
  final _outside = <(CadSpace, CadViewport?, Offset, double)>[];

  /// The block being edited, or null.
  CadBlock? get editedBlock => switch (_space) {
    CadBlockSpace(:final name) => drawing.block(name),
    _ => null,
  };

  /// Whether [e] refers to a block [editBlock] opens.
  bool canEditBlock(CadEntity e) =>
      editable &&
      e is CadInsert &&
      insertableBlocks(drawing).contains(drawing.block(e.block));

  /// Shows what the block [name] holds, to edit it. False when there is no
  /// such block, or it isn't this drawing's to change.
  bool editBlock(String name) {
    final block = drawing.block(name);
    if (!editable || !insertableBlocks(drawing).contains(block)) return false;
    final from = (_space, _inside, _center, _scale);
    final target = CadBlockSpace(block!.name);
    if (target == _space) return true;
    space = target;
    _outside.add(from);
    return true;
  }

  /// Gives the block [from] another name, everywhere it is used. False when
  /// [to] can't be a block's name (see [blockNameOf]) or another has it, or
  /// when the block isn't this drawing's to change.
  bool renameBlock(String from, String to) {
    final block = drawing.block(from), name = blockNameOf(to);
    if (!editable || !insertableBlocks(drawing).contains(block)) return false;
    if (name == null) return false;
    final same = drawing.block(name);
    if (same != null && !identical(same, block)) return false;
    session.renameBlock(
      block!.name,
      name,
      also: designsNaming(drawing, block.name, name),
      label: strings.undoRenameBlock,
    );
    return true;
  }

  /// Whether [deleteBlock] would: only when nothing refers to it.
  bool canDeleteBlock(String name) {
    final block = drawing.block(name);
    return editable &&
        insertableBlocks(drawing).contains(block) &&
        !blockReferences(drawing).containsKey(name.toUpperCase()) &&
        unusedDefinitions(
          drawing,
          kinds: const {CadDefinitionKind.blocks},
        ).blocks.contains(block);
  }

  bool deleteBlock(String name) {
    if (!canDeleteBlock(name)) return false;
    session.removeDefinitions(
      CadDefinitions(blocks: [drawing.block(name)!]),
      label: strings.undoDeleteBlock,
    );
    return true;
  }

  /// What is in the space shown that shows the block [name]: its references,
  /// or else what has one inside.
  List<CadEntity> _placesOfBlock(String name) {
    final showing = blocksShowing(drawing, name), key = name.toUpperCase();
    final all = [
      for (final e in entities)
        if (e is CadInsert && showing.contains(e.block.toUpperCase())) e,
    ];
    final own = [
      for (final e in all)
        if (e.block.toUpperCase() == key) e,
    ];
    return own.isEmpty ? all : own;
  }

  /// Selects the references of the block [name] that are here, or else what
  /// has one inside.
  void selectBlock(String name) {
    final on = _placesOfBlock(name).where(isSelectable).toList();
    select(on);
    if (on.isEmpty) note(strings.noteBlockNotHere(name));
  }

  /// Zooms to what [selectBlock] selects.
  void zoomToBlock(String name) {
    if (!zoomToObjects(_placesOfBlock(name))) {
      note(strings.noteBlockNotHere(name));
    }
  }

  /// Leaves the block being edited for what was shown before it, as it was.
  void closeBlock() {
    if (_space is! CadBlockSpace) return;
    while (_outside.isNotEmpty) {
      final (before, inside, center, scale) = _outside.removeLast();
      // Undo can take away a block that was open.
      if (before case CadBlockSpace(:final name)
          when before == _space || drawing.block(name) == null) {
        continue;
      }
      var back = before;
      if (before case CadLayoutSpace(:final layout)) {
        // The layout can have changed since, or be gone.
        final now = drawing.layouts
            .where((l) => l.block == layout.block)
            .firstOrNull;
        if (now == null) continue;
        back = CadLayoutSpace(now);
      }
      space = back;
      _fitPending = false;
      _center = center;
      _scale = scale;
      if (inside != null && _showing.contains(inside)) {
        enterViewport(inside);
      }
      notifyListeners();
      return;
    }
    space = const CadModelSpace();
  }

  /// Whether putting [added] into the current space would make the block
  /// being edited contain itself.
  bool wouldNest(Iterable<CadEntity> added) => switch (_space) {
    CadBlockSpace(:final name) => showsBlock(drawing, added, name),
    _ => false,
  };

  /// Gives every reference of [block] the attributes the block defines now,
  /// keeping their values. Returns how many there are.
  int updateAttributes(CadBlock block) {
    final swap = syncAttributes(block, session.allEntities);
    if (swap.isEmpty) return 0;
    _selection = [for (final e in _selection) swap[e] ?? e];
    swap.forEach(_followPrevious);
    session.replaceEverywhere(swap, label: strings.commandUpdateAttributes);
    return swap.length;
  }

  /// When [e] is a reference to a space of this drawing (a DGN sheet
  /// showing its design model), goes to that space to edit it there: what
  /// was at [screen] stays put at the same size, and is selected. False
  /// when [e] is anything else.
  bool openReference(CadEntity e, Offset screen) {
    if (!editable || e is! CadInsert || e.scale.x == 0 || e.scale.y == 0) {
      return false;
    }
    final block = drawing.block(e.block);
    final source = drawing.block(block?.viewOf ?? e.block)?.entities;
    if (block == null || source == null) return false;
    final target = spaces
        .where((s) => identical(_entitiesOf(s), source))
        .firstOrNull;
    if (target == null || target == _space) return false;
    final d = toWorld(screen) - Offset(e.position.x, e.position.y);
    final c = math.cos(e.rotation), s = math.sin(e.rotation);
    final at = Offset(
      (d.dx * c + d.dy * s) / e.scale.x + block.basePoint.x,
      (d.dy * c - d.dx * s) / e.scale.y + block.basePoint.y,
    );
    _goTo(target, at, screen, scale * e.scale.x.abs());
    return true;
  }

  // --- working in a viewport ---

  CadViewport? _inside;

  /// The viewport whose model is being worked on from the layout: points,
  /// picks and new objects are then in model space, seen through it.
  CadViewport? get activeViewport => _inside;

  /// Whether what is edited is on the sheet itself.
  bool get _onSheet => layout != null && _inside == null;

  List<CadEntity> get _sheetEntities => _entitiesOf(_space);

  /// The viewports of the current layout that show the model. The first one
  /// is the sheet itself.
  Iterable<CadViewport> get _showing => layout == null
      ? const []
      : _sheetEntities
            .whereType<CadViewport>()
            .skip(1)
            .where((v) => showsModel(v) && !_hidden.contains(v));

  /// Whether what the viewport being worked in shows is seen from another
  /// side than the top, for which the view needs a [lens].
  bool get isViewportTilted {
    final v = _inside;
    return v != null && !v.viewDirection.isUnitZ;
  }

  /// How the viewport being worked in shows the model, for a camera of the
  /// whole view: what it has in the viewport is where the sheet has it.
  OrbitCamera? get viewportCamera {
    final v = _inside;
    if (v == null) return null;
    final (right, up, back) = v.axes;
    final x = (_center.dx - v.center.x) / v.scale + v.viewCenter.x;
    final y = (_center.dy - v.center.y) / v.scale + v.viewCenter.y;
    return OrbitCamera.facing(right: right, back: back).copyWith(
      target: v.viewTarget + right * x + up * y,
      scale: _scale * v.scale,
    );
  }

  /// Has the viewport being worked in show the model as [camera] does; see
  /// [viewportCamera]. Not while it is locked.
  void aimViewport(OrbitCamera camera) {
    final v = _inside;
    if (v == null || v.locked) return;
    final (back, twist) = _aim(v, camera);
    final turned = scaleViewport(
      copyViewport(v, viewDirection: back, twist: twist),
      camera.scale / _scale,
    );
    final (across, up, _) = turned.axes;
    final d = camera.target - v.viewTarget;
    _look(
      copyViewport(
        turned,
        viewCenter: CadVec3(
          d.dot(across) - (_center.dx - v.center.x) / turned.scale,
          d.dot(up) - (_center.dy - v.center.y) / turned.scale,
        ),
      ),
    );
  }

  /// How a viewport looks as [camera] does: from where, and turned by what.
  static (CadVec3, double) _aim(CadViewport v, OrbitCamera camera) {
    var back = camera.backAxis;
    final right = camera.rightAxis;
    if ((back - CadVec3.unitZ).length < 1e-9) back = CadVec3.unitZ;
    final (x, y, _) = copyViewport(v, viewDirection: back, twist: 0).axes;
    final twist = math.atan2(-right.dot(y), right.dot(x));
    return (back, twist.abs() < 1e-9 ? 0 : twist);
  }

  /// Whether the viewport being worked in looks the way [camera] does.
  bool viewportLooksFrom(OrbitCamera camera) => switch (viewportCamera) {
    final now? =>
      (now.backAxis - camera.backAxis).length < 1e-6 &&
          (now.rightAxis - camera.rightAxis).length < 1e-6,
    null => false,
  };

  /// Turns the viewport being worked in to look the way [camera] does, at the
  /// scale it has. Not while it is locked.
  void turnViewportTo(OrbitCamera camera) {
    final v = _inside;
    if (v == null) return;
    if (v.locked) return note(strings.noteViewportLocked);
    final (back, twist) = _aim(v, camera);
    changeViewport(v, turnViewport(v, back, twist: twist, model: _modelBox));
  }

  /// Has it look straight down when it all but does.
  void straightenViewport() {
    final v = _inside;
    if (v == null || v.viewDirection.isUnitZ) return;
    if ((v.viewDirection.normalized() - CadVec3.unitZ).length > 0.05) return;
    final (right, _, _) = v.axes;
    // North up too, when that is nearly so.
    final angle = math.atan2(right.y, right.x);
    aimViewport(
      viewportCamera!.copyWith(
        yaw: -math.pi / 2,
        pitch: math.pi / 2,
        roll: angle.abs() < 0.05 ? 0 : -angle,
      ),
    );
  }

  /// Whether [lens] shows a picture of the viewport being worked in, so that
  /// the sheet is to leave it out.
  bool get viewportPictured => _pictured;
  bool _pictured = false;
  set viewportPictured(bool on) {
    if (on == _pictured) return;
    _pictured = on;
    if (_inside != null) _rebuildSheet();
    notifyListeners();
  }

  /// Shows the viewport being worked in without [lens] again. Tells no one,
  /// as the view that made it may be going away.
  void dropViewportLens(CadLens lens) {
    if (!identical(lens, _lens)) return;
    _lens = null;
    if (!_pictured) return;
    _pictured = false;
    if (_inside != null) _rebuildSheet();
  }

  /// Moves and zooms the view when that isn't up to the sheet.
  CadLens? get _mover => _inside == null ? _lens : null;

  /// The viewports of the current layout, without the first, which is the
  /// sheet itself.
  List<CadViewport> get viewports => layout == null
      ? const []
      : _sheetEntities.whereType<CadViewport>().skip(1).toList();

  /// The one at the point [p] of the sheet, whichever side it shows the
  /// model from, topmost first.
  CadViewport? viewportOn(Offset p) =>
      _showing.where((v) => _windowHolds(v, p)).lastOrNull;

  /// Puts [next] in the place of [v], also while that is being worked in.
  void changeViewport(CadViewport v, CadViewport next, {String? label}) {
    if (!editable || identical(v, next)) return;
    label ??= strings.entityViewport;
    if (_inside == null) return replaceEntity(v, next, label: label);
    session.change(_sheetEntities, replace: {v: next}, label: label);
  }

  /// [v] showing the model from [view], or as it was last looked at in space
  /// for null.
  CadViewport viewportFrom(CadViewport v, CadStandardView? view) {
    final now = view == null ? drawing.modelView : null;
    return turnViewport(
      v,
      view?.direction ?? now?.direction ?? CadVec3.unitZ,
      twist: now?.twist ?? 0,
      model: _modelBox,
    );
  }

  /// [v] with all of the model in it, at the largest usual scale that does
  /// that. Null when there is nothing in the model.
  CadViewport? viewportFitted(CadViewport v) {
    final box = _modelBox, l = layout;
    return box == null || l == null
        ? null
        : fitViewport(v, box, fullSize: fullSizeScale(drawing, l));
  }

  /// The model from the front, above, the side and a corner in [window] on
  /// the sheet (see [fourViewports]), selected. False when there is nothing
  /// to show or no room.
  bool addFourViewports(CadBounds window, {bool firstAngle = false}) {
    final box = _modelBox, l = layout;
    // The room between them, for dimensions: 5 mm of paper.
    final gap = 5 * (l?.unitsPerMm ?? window.width / 300);
    if (box == null ||
        l == null ||
        window.width <= 2 * gap ||
        window.height <= 2 * gap) {
      return false;
    }
    addEntities(
      fourViewports(
        newProps,
        window,
        box,
        fullSize: fullSizeScale(drawing, l),
        gap: gap,
        firstAngle: firstAngle,
      ),
      label: strings.commandFourViews,
      select: true,
    );
    return true;
  }

  (CadVec3, CadVec3)? get _modelBox {
    final o = _modelScene.origin;
    final box = _modelScene.box((i) => i.primitive.isShown(isLayerVisible));
    return box == null ? null : (box.$1 + o, box.$2 + o);
  }

  /// The viewport shown at [screen] that can be worked in, topmost first.
  CadViewport? viewportAt(Offset screen) {
    final p = _toSheet(screen);
    return _showing.where((v) => _windowHolds(v, p)).lastOrNull;
  }

  static bool _windowHolds(CadViewport v, Offset p) =>
      viewportHolds(v, p.dx, p.dy);

  /// Whether [screen] is in the viewport being worked in.
  bool isInActiveViewport(Offset screen) {
    final v = _inside;
    return v != null && _windowHolds(v, _toSheet(screen));
  }

  /// Goes to work on the model in the viewport at [screen], without leaving
  /// the layout. False when there is none, or it isn't a plan view.
  bool openViewport(Offset screen) {
    final v = viewportAt(screen);
    if (!editable || v == null || identical(v, _inside)) return false;
    enterViewport(v);
    return true;
  }

  /// See [openViewport].
  void enterViewport(CadViewport v) => _switchTo(v);

  /// Goes back to working on the sheet.
  void leaveViewport() {
    if (_inside != null) _switchTo(null);
  }

  void _switchTo(CadViewport? v) {
    _cancelCommand();
    _gripDrag = null;
    _selection = [];
    _views.clear();
    _inside = v;
    _pictured = false;
    _rebuild();
    notifyListeners();
  }

  /// Scale of the viewport being worked in, as a fraction of true size.
  double? get activeViewportScale {
    final v = _inside, l = layout;
    return v == null || l == null ? null : v.scale / fullSizeScale(drawing, l);
  }

  set activeViewportScale(double? scale) {
    final v = _inside, l = layout;
    if (v == null || l == null || scale == null || v.locked) return;
    _replaceInside(
      scaleViewport(v, scale * fullSizeScale(drawing, l)),
      strings.entityViewport,
    );
  }

  /// The viewports that [setViewportStyle] changes: the one being worked in,
  /// or those selected on the sheet, or the only one there.
  List<CadViewport> get viewportsToStyle {
    if (layout == null) return const [];
    if (_inside case final v?) return [v];
    final all = _sheetEntities.whereType<CadViewport>().skip(1).toList();
    final chosen = [
      for (final v in all)
        if (_selection.any((e) => identical(e, v))) v,
    ];
    return chosen.isEmpty && all.length == 1 ? all : chosen;
  }

  /// Shows the parts in [viewportsToStyle] in [style].
  void setViewportStyle(CadViewStyle style, {String? label}) {
    label ??= strings.entityViewport;
    if (_inside case final v?) {
      return _replaceInside(copyViewport(v, style: style), label);
    }
    final views = viewportsToStyle;
    if (views.isEmpty) return;
    replaceEntities({
      for (final v in views) v: copyViewport(v, style: style),
    }, label: label);
  }

  /// Whether zooming and panning in the viewport moves the sheet instead of
  /// changing what the viewport shows.
  bool get activeViewportLocked => _inside?.locked ?? false;

  set activeViewportLocked(bool locked) {
    final v = _inside;
    if (v == null || v.locked == locked) return;
    _replaceInside(copyViewport(v, locked: locked), strings.entityViewport);
  }

  /// The viewport whose own layers [setFrozenInViewport] and
  /// [setLookInViewport] change: the one being worked in, or else the only
  /// one selected.
  CadViewport? get layersViewport =>
      _inside ?? _selection.whereType<CadViewport>().singleOrNull;

  /// Whether [layersViewport] hides [layer], which others show.
  bool isFrozenInViewport(String layer) => switch (layersViewport) {
    final v? => isFrozenIn(v, layer),
    null => false,
  };

  void setFrozenInViewport(String layer, bool frozen) {
    final v = layersViewport;
    if (v == null || isFrozenIn(v, layer) == frozen) return;
    changeViewport(
      v,
      freezeIn(v, layer, frozen),
      label: frozen ? strings.undoFreezeLayer : strings.undoThawLayer,
    );
  }

  /// How [layersViewport] shows [layer] instead of as the layer says.
  CadLayerLook? lookInViewport(String layer) => switch (layersViewport) {
    final v? => layerLookIn(v, layer),
    null => null,
  };

  void setLookInViewport(String layer, CadLayerLook? look) {
    final v = layersViewport;
    if (v == null) return;
    changeViewport(
      v,
      withLayerLook(v, layer, look),
      label: strings.undoLayerColor,
    );
  }

  /// The layer of the model at [p] as [v] shows it, while on the sheet or
  /// working inside [v].
  String? layerIn(CadViewport v, Offset p) {
    if (scale <= 0) return null;
    final e = _inside == null ? null : visibleEntityAt(p);
    return layerNearest(
      e != null
          ? _pick.primitivesOf(e)
          : _displayList.primitives.where(
              (g) => g is CadClipGroup && identical(g.source, v),
            ),
      p.dx,
      p.dy,
      pickRadius / scale,
      include: isLayerVisible,
    );
  }

  void _replaceInside(CadViewport next, String label) =>
      session.change(_sheetEntities, replace: {_inside!: next}, label: label);

  /// Shows something else in the viewport: zooming and panning in it.
  void _look(CadViewport next) {
    if (identical(next, _inside)) return;
    session.adjust(
      _sheetEntities,
      _inside!,
      next,
      label: strings.entityViewport,
      step: _command == null && _gripDrag == null,
      // Undoing hidden objects goes by the edit they were hidden after.
      merge: !_hidLast,
    );
  }

  /// Keeps hold of the viewport being worked in through an edit that
  /// replaced it, and leaves it when it is gone. True when there is nothing
  /// more to redraw than its view.
  bool _followInside() {
    final v = _inside;
    if (v == null) return false;
    if (session.lastLayerChange case final layers?) {
      _inside = layers.replaced[v] as CadViewport? ?? v;
      return false;
    }
    final change = session.lastChange;
    if (_sheetEntities.any((e) => identical(e, v))) return false;
    CadEntity? next;
    if (change != null && change.added.length == change.removed.length) {
      final i = change.removed.indexWhere((e) => identical(e, v));
      if (i >= 0) next = change.added[i];
    }
    if (next is! CadViewport || !showsModel(next)) {
      _inside = null;
      _selection = [];
      _gripDrag = null;
      _measureFrom = null;
      _measurement = null;
      _cancelCommand();
      return false;
    }
    _inside = next;
    if (next.viewDirection.isUnitZ != v.viewDirection.isUnitZ) {
      _pictured = false;
      _rebuildSheet();
    }
    if (!identical(next.frozenLayers, v.frozenLayers) ||
        !identical(next.layerLooks, v.layerLooks) ||
        change!.added.any((e) => !identical(e, next) && !_seesModel(e))) {
      return false;
    }
    if (change.added.length > 1) _rebuildSheet();
    return true;
  }

  /// Whether [e] is a dimension on a sheet that follows the model.
  static bool _seesModel(CadEntity e) =>
      e is CadDimension && e.links.any((l) => l?.viewport != null);

  /// Shows [target] with its point [at] under [screen], and selects what is
  /// there.
  void _goTo(CadSpace target, Offset at, Offset screen, double scale) {
    space = target;
    _fitPending = false;
    _scale = scale;
    _center = at;
    _center += at - toWorld(screen);
    final hit = entityAt(at);
    select([?hit]);
  }

  /// Spaces the drawing offers: model plus every non-empty layout, and the
  /// one shown.
  List<CadSpace> get spaces => [
    const CadModelSpace(),
    for (final l in drawing.layouts)
      if (identical(l, layout) ||
          (drawing.block(l.block)?.entities.length ?? 0) > 0)
        CadLayoutSpace(l),
  ];

  /// Adds a layout with one viewport showing the model, and goes there.
  void newLayout() {
    final model = CadDisplayListBuilder(drawing).buildModel();
    addLayout(
      makeLayout(
        drawing,
        model.robustBounds(include: isLayerVisible),
        props: newProps,
      ),
      label: strings.newLayout,
    );
  }

  /// Copies [l] with everything on it, and goes to the copy.
  void copyOfLayout(CadLayout l) =>
      addLayout(duplicateLayout(drawing, l), label: strings.copyLayout);

  /// Adds a layout and what is on it, with the names in [define] that it
  /// uses, and goes there.
  void addLayout(
    (CadLayout, CadBlock) made, {
    required String label,
    CadDefinitions define = const CadDefinitions(),
  }) {
    _cancelCommand();
    session.changeLayouts(
      [...drawing.layouts, made.$1],
      add: [made.$2],
      define: define,
      label: label,
    );
    space = CadLayoutSpace(made.$1);
  }

  /// Gives [l] another name; false when it can't have it (see
  /// [layoutNameProblem]).
  bool renameLayout(CadLayout l, String name) {
    if (layoutNameProblem(drawing, name, l) != null) return false;
    if (name.trim() != l.name) {
      _changeLayout(l, copyLayout(l, name: name.trim()), strings.renameLayout);
    }
    return true;
  }

  /// Puts [l] on paper of [width] by [height] millimetres. What is on it
  /// stays where it is from the corner of the paper.
  void setPaper(CadLayout l, double width, double height) {
    // The whole sheet shows, as it can reach out of view now.
    if (identical(l, layout) && _inside == null) _fitPending = true;
    _changeLayout(
      l,
      copyLayout(
        l,
        page: pageWithPaper(l.page, width, height),
        unitsPerMm: l.unitsPerMm ?? sheetUnitsPerMm(drawing),
      ),
      strings.pageSetup,
    );
  }

  void _changeLayout(CadLayout l, CadLayout to, String label) =>
      session.changeLayouts([
        for (final e in drawing.layouts) identical(e, l) ? to : e,
      ], label: label);

  /// Takes [l] and everything on it out of the drawing.
  void deleteLayout(CadLayout l) => session.changeLayouts([
    for (final e in drawing.layouts)
      if (!identical(e, l)) e,
  ], label: strings.deleteLayout);

  /// Keeps to the current layout through an edit that changed it, and goes
  /// to model space when it is gone.
  void _followSpace() {
    final now = layout;
    if (now == null || drawing.layouts.any((l) => identical(l, now))) return;
    final next = drawing.layouts.where((l) => l.block == now.block).firstOrNull;
    if (next != null) {
      _space = CadLayoutSpace(next);
      return;
    }
    _cancelCommand();
    _space = const CadModelSpace();
    _inside = null;
    _gripDrag = null;
    _selection = [];
    _measureFrom = null;
    _measurement = null;
    _fitPending = true;
  }

  /// The layout shown, or null in model space.
  CadLayout? get layout => switch (_space) {
    CadLayoutSpace(:final layout) => layout,
    CadModelSpace() || CadBlockSpace() => null,
  };

  /// The sheet of paper the current layout is plotted on, in its units, and
  /// the part of it a plotter can print on. Null in model space, and when the
  /// drawing doesn't say.
  ({CadBounds sheet, CadBounds printable})? get paper {
    final shown = sheetList;
    if (_paperOf == shown) return _paper;
    _paperOf = shown;
    final page = layout?.page;
    final content = CadBounds()..addBounds(shown.bounds);
    if (_inside case final v?) content.addBounds(viewportBounds(v));
    final at = page?.place(content, layout?.unitsPerMm);
    if (page == null || at == null) return _paper = null;
    final u = at.unitsPerMm;
    final x1 = at.x + page.width * u, y1 = at.y + page.height * u;
    return _paper = (
      sheet: CadBounds()
        ..add(at.x, at.y)
        ..add(x1, y1),
      printable: CadBounds()
        ..add(at.x + page.left * u, at.y + page.bottom * u)
        ..add(x1 - page.right * u, y1 - page.top * u),
    );
  }

  CadDisplayList? _paperOf;
  ({CadBounds sheet, CadBounds printable})? _paper;

  /// What is being edited: the current space, or the model as seen in
  /// [activeViewport].
  late CadDisplayList _displayList;
  CadDisplayList get displayList => _displayList;

  /// The sheet round [activeViewport], without that viewport; the same as
  /// [displayList] when working in none.
  CadDisplayList get sheetList => _sheetList ?? _displayList;
  CadDisplayList? _sheetList;

  /// Visibility by layer name as objects spell it, looked up for every
  /// primitive. When editing, a cache of the drawing's layers; otherwise
  /// also what the user has shown and hidden.
  final Map<String, bool> _layerVisible = {};
  final Map<String, bool> _layerLocked = {};

  /// Layers used by the current space, sorted by name.
  List<String> get layers =>
      (_displayList.layers.toList()..sort((a, b) => a.compareTo(b)));

  /// Layers to list: those the space uses, plus (when editing) every
  /// layer the drawing defines, sorted by name.
  List<String> get listedLayers {
    if (!editable) return layers;
    final names = <String>{..._displayList.layers};
    final known = {for (final n in names) n.toUpperCase()};
    for (final l in drawing.layers.values) {
      if (known.add(l.name.toUpperCase())) names.add(l.name);
    }
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  /// Locked layers draw and snap but can't be selected.
  bool isLayerLocked(String layer) =>
      _layerLocked[layer] ??= drawing.layer(layer)?.locked ?? false;

  /// Whether objects on [layer] can be selected (visible and unlocked).
  bool isLayerSelectable(String layer) =>
      isLayerVisible(layer) && !isLayerLocked(layer);

  /// Whether [e] can be selected, and so edited: some of it shows, and its
  /// own layer isn't locked. A block reference goes by the layer it is on,
  /// not by those of the objects in the block.
  bool isSelectable(CadEntity e) =>
      _isPickable(e) && _pick.shows(e, isLayerVisible);

  bool _isPickable(CadEntity e) =>
      !isLayerLocked(e.props.layer) &&
      !_hidden.contains(e) &&
      (_command?.canPick(e) ?? true);

  CadLayer _layerDef(String name) => drawing.layer(name) ?? CadLayer(name);

  void setLayerColor(String name, CadColor color) => session.putLayer(
    _layerDef(name).copyWith(color: color),
    label: strings.undoLayerColor,
  );

  void setLayerLocked(String name, bool locked) => session.putLayer(
    _layerDef(name).copyWith(locked: locked),
    label: locked ? strings.undoLockLayer : strings.undoUnlockLayer,
  );

  /// A frozen layer is hidden, along with everything in the blocks placed
  /// on it.
  bool isLayerFrozen(String layer) => drawing.layer(layer)?.frozen ?? false;

  /// Freezes or thaws a layer. Returns false for the current layer, which
  /// can't be frozen.
  bool setLayerFrozen(String name, bool frozen) {
    if (frozen && _isCurrent(name)) return false;
    if (isLayerFrozen(name) == frozen) return true;
    session.putLayer(
      _layerDef(name).copyWith(frozen: frozen),
      label: frozen ? strings.undoFreezeLayer : strings.undoThawLayer,
    );
    return true;
  }

  /// LAYFRZ: freezes [names] in one step, in the viewport being worked in
  /// if there is one, else in the whole drawing. The current layer stays as
  /// it is, except in a viewport. Returns false when that left it out.
  bool freezeLayers(Iterable<String> names) {
    if (_inside case final v?) {
      final more = [
        for (final n in names)
          if (!isFrozenInViewport(n)) n,
      ];
      if (more.isNotEmpty) {
        _replaceInside(
          copyViewport(v, frozenLayers: [...v.frozenLayers, ...more]),
          strings.undoFreezeLayer,
        );
      }
      return true;
    }
    session.putLayers([
      for (final n in names)
        if (!_isCurrent(n) && !isLayerFrozen(n))
          _layerDef(n).copyWith(frozen: true),
    ], label: strings.undoFreezeLayer);
    return !names.any(_isCurrent);
  }

  /// LAYTHW: thaws every layer of the drawing. False when none is frozen.
  bool thawAllLayers() {
    final frozen = [
      for (final l in drawing.layers.values)
        if (l.frozen) l.copyWith(frozen: false),
    ];
    session.putLayers(frozen, label: strings.undoThawLayer);
    return frozen.isNotEmpty;
  }

  /// LAYON: turns every layer of the drawing on, but thaws none. False when
  /// none is off.
  bool turnOnAllLayers() {
    final off = [
      for (final l in drawing.layers.values)
        if (!l.on) l.copyWith(on: true),
    ];
    session.putLayers(off, label: strings.undoLayerVisibility);
    return off.isNotEmpty;
  }

  /// LAYLCK: locks [names] in one step.
  void lockLayers(Iterable<String> names) => session.putLayers([
    for (final n in names)
      if (!isLayerLocked(n)) _layerDef(n).copyWith(locked: true),
  ], label: strings.undoLockLayer);

  bool _isCurrent(String layer) =>
      currentLayer.toUpperCase() == layer.toUpperCase();

  final _layerView = Object();

  /// Applies a checked layer definition and optional change of current
  /// layer together, including when another view undoes the edit.
  void defineLayer(
    CadLayer layer, {
    String? from,
    bool current = false,
    required String label,
  }) => session.defineLayer(
    layer,
    from: from,
    label: label,
    previous: current ? (view: _layerView, name: currentLayer) : null,
  );

  /// Adds a layer (white, continuous) and makes it current. Returns false
  /// when the name is empty or taken.
  bool addLayer(String name) {
    final n = name.trim();
    if (n.isEmpty || drawing.layer(n) != null) return false;
    session.putLayer(CadLayer(n), label: strings.newLayer);
    currentLayer = n;
    return true;
  }

  Set<String>? _usedLayers;

  /// Upper-case names of layers with objects on them anywhere in the
  /// drawing.
  Set<String> get _layersInUse => _usedLayers ??= session.layersInUse();

  /// Layer 0 is part of every drawing, and a `|` marks a layer that
  /// belongs to a referenced drawing.
  bool canRenameLayer(String name) => name != '0' && !name.contains('|');

  /// Renames a layer and moves its objects along. Returns false when the
  /// layer can't be renamed or the new name is empty or taken.
  bool renameLayer(String from, String to) {
    final n = to.trim();
    if (!canRenameLayer(from) || n.isEmpty) return false;
    final old = _layerDef(from).name;
    if (n == old) return true;
    // A change of case only is still the same layer.
    if (n.toUpperCase() != old.toUpperCase() &&
        (drawing.layer(n) != null || _layersInUse.contains(n.toUpperCase()))) {
      return false;
    }
    session.renameLayer(old, n, label: strings.undoRenameLayer);
    return true;
  }

  /// Whether [deleteLayer] would: not for layer 0, the current layer, or
  /// a layer with objects on it, even in a block or another space.
  bool canDeleteLayer(String name) =>
      canRenameLayer(name) &&
      !_isCurrent(name) &&
      drawing.layer(name) != null &&
      !_layersInUse.contains(name.toUpperCase());

  bool deleteLayer(String name) {
    if (!canDeleteLayer(name)) return false;
    session.removeLayer(name, label: strings.undoDeleteLayer);
    return true;
  }

  bool isLayerVisible(String layer) =>
      _layerVisible[layer] ??= drawing.layer(layer)?.visible ?? true;

  void setLayerVisible(String layer, bool visible) =>
      _setLayersVisible({layer: visible});

  /// Whether [isolateLayers] locks the other layers instead of turning them
  /// off.
  bool isolateByLocking = false;

  /// Layers [isolateLayers] changed, as they were.
  Map<String, CadLayer> _beforeIsolating = {};

  /// Turns off (or locks) every layer but those [es] are on or show things
  /// on. The current layer becomes one of them, if it isn't.
  void isolateLayers(Iterable<CadEntity> es) {
    final keep = <String>{};
    void drawn(CadPrimitive p) {
      keep.add(p.layer.toUpperCase());
      if (p is CadClipGroup) p.children.forEach(drawn);
    }

    for (final e in es) {
      keep.add(e.props.layer.toUpperCase());
      _pick.primitivesOf(e).forEach(drawn);
    }
    if (keep.isEmpty) return;
    final change = [
      for (final name in {...listedLayers, currentLayer})
        if (!keep.contains(name.toUpperCase()) &&
            (isolateByLocking ? !isLayerLocked(name) : isLayerVisible(name)))
          _layerDef(name),
    ];
    if (!keep.contains(currentLayer.toUpperCase())) {
      currentLayer = _layerDef(es.first.props.layer).name;
    }
    _beforeIsolating = {for (final l in change) l.name: l};
    session.putLayers([
      for (final l in change)
        isolateByLocking ? l.copyWith(locked: true) : l.copyWith(on: false),
    ], label: strings.undoLayerVisibility);
  }

  /// Turns the layers [isolateLayers] turned off back on (or unlocks them),
  /// keeping what else was changed since. False when there are none.
  bool restoreIsolatedLayers() {
    final back = [
      for (final was in _beforeIsolating.values)
        if (drawing.layer(was.name) case final now?
            when now.on != was.on || now.locked != was.locked)
          now.copyWith(on: was.on, locked: was.locked),
    ];
    _beforeIsolating = {};
    session.putLayers(back, label: strings.undoLayerVisibility);
    return back.isNotEmpty;
  }

  /// Selects what is on [layer] in the current space. An object in a block
  /// isn't: the block is by the layer it is on itself.
  void selectLayer(String layer) {
    final u = layer.toUpperCase();
    final on = [
      for (final e in entities)
        if (e.props.layer.toUpperCase() == u && isSelectable(e)) e,
    ];
    select(on);
    if (on.isEmpty) note(strings.noteNothingOnLayer(layer));
  }

  /// Zooms to the objects with anything on [layer], also inside of blocks.
  void zoomToLayer(String layer) {
    final match = matchLayer(layer);
    final on = [
      for (final e in entities)
        if (primitivesMatching(_pick.primitivesOf(e), match).isNotEmpty) e,
    ];
    if (!isLayerVisible(layer) || !zoomToObjects(on)) {
      note(strings.noteNothingOnLayer(layer));
    }
  }

  /// Shows only [layer] in the current space.
  void soloLayer(String layer) {
    final u = layer.toUpperCase();
    _setLayersVisible({for (final l in layers) l: l.toUpperCase() == u});
  }

  void setLayersVisible(Iterable<String> names, bool visible) =>
      _setLayersVisible({for (final l in names) l: visible});

  void setAllLayersVisible(bool visible) =>
      _setLayersVisible({for (final l in layers) l: visible});

  /// Turns layers on or off as one undoable change to the drawing, so it
  /// is saved with it. Showing a frozen layer thaws it. A viewer that
  /// can't edit only changes what it shows.
  void _setLayersVisible(Map<String, bool> want) {
    final change = {
      for (final e in want.entries)
        if (isLayerVisible(e.key) != e.value) e.key: e.value,
    };
    if (change.isEmpty) return;
    if (!editable) {
      _layerVisible.addAll(change);
      _contentVersion++;
      _visualVersion++;
      notifyListeners();
      return;
    }
    session.putLayers([
      for (final MapEntry(:key, :value) in change.entries)
        value
            ? _layerDef(key).copyWith(on: true, frozen: false)
            : _layerDef(key).copyWith(on: false),
    ], label: strings.undoLayerVisibility);
  }

  /// Number of the current space's layers that are visible.
  int get visibleLayerCount => layers.where(isLayerVisible).length;

  bool _lineweights = true;

  /// Whether lines are drawn at their lineweight (when the drawing says
  /// what its units are); off draws every line as a hairline.
  bool get showLineweights => _lineweights;
  set showLineweights(bool value) {
    if (value == _lineweights) return;
    _lineweights = value;
    _contentVersion++;
    _visualVersion++;
    notifyListeners();
  }

  int _modelColor, _sheetColor = CadAids.sheetColorAtFirst;

  /// What the model and blocks are drawn on, 0xRRGGBB. As in AutoCAD this
  /// and [sheetColor] belong to the program: no drawing keeps them, and
  /// what is printed or exported doesn't follow them.
  int get modelColor => _modelColor;
  set modelColor(int rgb) => _setColors(rgb, _sheetColor);

  /// The colour of the paper of the sheets, 0xRRGGBB.
  int get sheetColor => _sheetColor;
  set sheetColor(int rgb) => _setColors(_modelColor, rgb);

  void _setColors(int model, int sheet) {
    if (model == _modelColor && sheet == _sheetColor) return;
    _modelColor = model;
    _sheetColor = sheet;
    _contentVersion++;
    _visualVersion++;
    notifyListeners();
  }

  /// The colour behind what is shown now. A viewport of a sheet that is
  /// being worked in stays on the sheet's paper.
  int get background => layout == null ? _modelColor : _sheetColor;

  /// Whether [background] is dark, so that what has no colour of its own
  /// (colour 7) shows in white and not in black.
  bool get darkBackground =>
      ui.Color(0xFF000000 | background).computeLuminance() < 0.18;

  /// Turns the background of the kind of space that is shown dark or white.
  set darkBackground(bool value) {
    if (value == darkBackground) return;
    final rgb = value ? CadAids.modelColorAtFirst : 0xFFFFFF;
    layout == null ? modelColor = rgb : sheetColor = rgb;
  }

  /// Bumped whenever the cached picture must be re-recorded.
  int get contentVersion => _contentVersion;
  int _contentVersion = 0;

  /// Bumped when how a display list is drawn changes (visibility, colours,
  /// lineweights, images, [redraw]), without changing the list itself.
  int get visualVersion => _visualVersion;
  int _visualVersion = 0;

  /// Cached display lists per space so switching between model and sheets
  /// reuses the built lists and feeds model space into layout viewports.
  final _spaceLists = <CadSpace, CadDisplayList>{};
  int _spaceCacheRev = -1;
  Set<CadEntity>? _spaceCacheHidden;
  int _spaceCacheFonts = -1;
  int _regenCount = 0;
  int _spaceCacheRegen = -1;

  void _syncSpaceCache() {
    if (_spaceCacheRev != session.revision ||
        !identical(_spaceCacheHidden, _hidden) ||
        _spaceCacheFonts != drawing.fonts.length ||
        _spaceCacheRegen != _regenCount) {
      _spaceLists.clear();
      _spaceCacheRev = session.revision;
      _spaceCacheHidden = _hidden;
      _spaceCacheFonts = drawing.fonts.length;
      _spaceCacheRegen = _regenCount;
    }
  }

  /// Draws text in the SHX fonts [find] has that the drawing names and
  /// came without. Returns how many there are.
  int addFonts(CadReferenceLoader find) {
    final count = addShxFonts(drawing, find);
    if (count > 0) {
      _regenCount++;
      _rebuildList();
      notifyListeners();
    }
    return count;
  }

  /// Draws the same again, when what it is drawn with has changed.
  void redraw() {
    _contentVersion++;
    _visualVersion++;
    notifyListeners();
  }

  /// Draws everything afresh from the drawing (AutoCAD's REGEN).
  void regenerate() {
    _regenCount++;
    _rebuildList();
    notifyListeners();
  }

  void _rebuild() {
    _rebuildList();
    _forgetTracks();
    _measureFrom = null;
    _measurement = null;
  }

  void _rebuildList() =>
      CadDiagnostics.time('Drawing list, whole', _rebuildWholeList);

  void _rebuildWholeList() {
    final inside = _inside;
    _syncSpaceCache();
    if (inside == null) {
      if (_spaceLists[_space] case final cached?) {
        _displayList = cached;
        _sheetList = null;
        _listChanged();
        return;
      }
    }
    final b = CadDisplayListBuilder(
      drawing,
      hidden: _hidden,
      frozenLayers: inside?.frozenLayers ?? const [],
      layerLooks: inside?.layerLooks ?? const {},
    );
    _displayList = switch (_space) {
      CadLayoutSpace(:final layout) when inside == null => b.buildLayout(
        layout,
        model: _spaceLists[const CadModelSpace()],
      ),
      CadBlockSpace(:final name) => b.buildBlock(
        drawing.block(name) ?? CadBlock(name),
      ),
      _ => b.buildModel(),
    };
    if (inside == null) {
      _spaceLists[_space] = _displayList;
    }
    _sheetList = null;
    if (inside != null) _rebuildSheet();
    _listChanged();
  }

  void _listChanged({bool keepPick = false}) {
    _snapIndex = null;
    if (!keepPick) _pickIndex = null;
    _osnapIndex = null;
    _hiddenHere = null;
    _selectionVersion++;
    _contentVersion++;
  }

  void _rebuildSheet() {
    final v = _inside!;
    _sheetList = CadDisplayListBuilder(drawing, hidden: _hidden).buildLayout(
      layout!,
      except: isViewportTilted && !_pictured ? null : v,
      model: v.frozenLayers.isEmpty && v.layerLooks.isEmpty
          ? _displayList
          : null,
    );
  }

  // --- hiding objects ---

  /// Objects hidden one by one (HIDEOBJECTS, ISOLATEOBJECTS), in any space.
  /// Only the view knows: the drawing isn't changed, and a saved file shows
  /// them.
  Set<CadEntity> _hidden = Set.identity();
  int? _hiddenHere;

  /// What was hidden before each hiding, and the [CadEditSession.revision]
  /// it was done at, for undo.
  final _hideSteps = <({int revision, Set<CadEntity> before, String label})>[];

  Set<CadEntity> get hiddenObjects => Set.unmodifiable(_hidden);

  /// How many objects of the current space are hidden.
  int get hiddenCount => _hidden.isEmpty
      ? 0
      : _hiddenHere ??= entities.where(_hidden.contains).length;

  /// The entities of the current space, without those hidden one by one.
  List<CadEntity> get shownEntities => _hidden.isEmpty
      ? entities
      : [
          for (final e in entities)
            if (!_hidden.contains(e)) e,
        ];

  void hideObjects(Iterable<CadEntity> es) => _setHidden(
    Set.identity()
      ..addAll(_hidden)
      ..addAll(es),
  );

  /// Shows [es] again, where [hideObjects] hid them.
  void showObjects(Iterable<CadEntity> es) {
    final back = Set<CadEntity>.identity()..addAll(es);
    _setHidden(Set.identity()..addAll(_hidden.where((e) => !back.contains(e))));
  }

  /// Lines in space, in drawing coordinates, to point something out with:
  /// drawn over the plan and the turned view alike.
  List<List<CadVec3>> get outlines => _outlines;
  List<List<CadVec3>> _outlines = const [];
  set outlines(List<List<CadVec3>> lines) {
    if (lines.isEmpty && _outlines.isEmpty) return;
    _outlines = lines;
    notifyListeners();
  }

  /// What is pointed at in a list beside the drawing, shown over everything
  /// else. Notifies by itself, as [pointer] does, so that going
  /// along a list doesn't rebuild the panels.
  final ValueNotifier<CadHighlight?> highlight = ValueNotifier(null);

  /// Hides everything in the current space but [es].
  void isolateObjects(Iterable<CadEntity> es) {
    final keep = Set<CadEntity>.identity()..addAll(es);
    // The sheet's own viewport and the like draw nothing.
    hideObjects(
      entities.where((e) => !keep.contains(e) && _pick.boundsOf(e) != null),
    );
  }

  /// Shows what was hidden in the current space, or in every other when
  /// nothing here was. False when nothing is hidden.
  bool showHiddenObjects() {
    if (_hidden.isEmpty) return false;
    final here = Set<CadEntity>.identity()..addAll(entities);
    final left = Set<CadEntity>.identity()
      ..addAll(_hidden.where((e) => !here.contains(e)));
    _setHidden(left.length == _hidden.length ? Set.identity() : left);
    return true;
  }

  void _setHidden(Set<CadEntity> next, {bool undoing = false}) {
    if (next.length == _hidden.length) return;
    if (!undoing) {
      _hideSteps.add((
        revision: session.revision,
        before: _hidden,
        label: next.length > _hidden.length
            ? strings.commandHideObjects
            : strings.commandShowHidden,
      ));
    }
    _hidden = next;
    _rebuildList();
    _dropUnselectable();
    notifyListeners();
  }

  bool get _hidLast =>
      _hideSteps.isNotEmpty && _hideSteps.last.revision == session.revision;

  /// Whether [undo] has something to undo: an edit, or hiding objects.
  bool get canUndo => _hidLast || session.canUndo;

  /// What [undo] undoes.
  String? get undoLabel => _hidLast ? _hideSteps.last.label : session.undoLabel;

  // --- units ---

  /// Short unit label for lengths in the current space ('mm', 'm', 'ft'),
  /// or '' when the drawing doesn't say.
  String get unitLabel => switch (_space) {
    CadLayoutSpace(:final layout) when _inside == null =>
      switch (layout.unitsPerMm) {
        1 => 'mm',
        final u? when (u * 25.4 - 1).abs() < 1e-9 => 'in',
        _ => '',
      },
    _ => switch (drawing.units) {
      CadUnits.unitless => '',
      CadUnits.inches => 'in',
      CadUnits.feet => 'ft',
      CadUnits.miles => 'mi',
      CadUnits.millimeters => 'mm',
      CadUnits.centimeters => 'cm',
      CadUnits.meters => 'm',
      CadUnits.kilometers => 'km',
    },
  };

  /// A length in drawing units with sensible precision and the unit label.
  String formatLength(double v) {
    final mag = v.abs() < 1e-12 ? 0 : (math.log(v.abs()) / math.ln10).floor();
    final digits = (3 - mag).clamp(0, 4);
    final u = unitLabel;
    return u.isEmpty
        ? v.toStringAsFixed(digits)
        : '${v.toStringAsFixed(digits)} $u';
  }

  /// [formatLength] in the UI locale's digits and decimal separator, for
  /// readouts (measurements, properties) rather than values a user
  /// retypes, which keep AutoCAD's period.
  /// With [like], to as many decimals as that would have.
  String formatMeasurement(double v, {double? like}) {
    final size = (like ?? v).abs();
    final mag = size < 1e-12 ? 0 : (math.log(size) / math.ln10).floor();
    final digits = (3 - mag).clamp(0, 4);
    final u = unitLabel;
    final n = formatDecimal(v, digits, strings.localeName);
    return u.isEmpty ? n : '$n $u';
  }

  /// An area in drawing units squared, in the UI locale's digits. In a model
  /// drawn in small units the area follows in square metres or feet.
  String formatArea(double v) {
    String number(double v) {
      final mag = v.abs() < 1e-12 ? 0 : (math.log(v.abs()) / math.ln10).floor();
      return formatDecimal(v, (3 - mag).clamp(0, 4), strings.localeName);
    }

    final u = unitLabel;
    if (u.isEmpty) return number(v);
    final (String, double)? big = _onSheet
        ? null
        : switch (drawing.units) {
            CadUnits.millimeters => ('m', 1e6),
            CadUnits.centimeters => ('m', 1e4),
            CadUnits.inches => ('ft', 144),
            _ => null,
          };
    final area = '${number(v)} $u²';
    return big == null ? area : '$area (${number(v / big.$2)} ${big.$1}²)';
  }

  /// An angle in degrees with [digits] decimals and a degree sign, in the
  /// UI locale's digits.
  String formatAngle(double degrees, [int digits = 1]) =>
      '${formatDecimal(degrees, digits, strings.localeName)}°';

  /// A coordinate rounded to what one screen pixel resolves.
  String formatCoordinate(double v) {
    final digits = scale <= 0
        ? 2
        : (math.log(scale) / math.ln10).ceil().clamp(0, 6);
    return v.toStringAsFixed(digits);
  }

  // --- view transform ---

  // --- turned in space ---

  /// How the model is seen while it is turned in space; null for the plan.
  CadLens? get lens => _lens;
  CadLens? _lens;
  set lens(CadLens? l) {
    if (identical(l, _lens)) return;
    _lens = l;
    pointer.value = null;
    notifyListeners();
  }

  /// How high the points clicked now are: as high as the first point of the
  /// running command.
  double get height => _height;
  double _height = 0;

  /// What was seen at a point last pointed at, which [entityAt] can't tell
  /// from the point alone when things are above each other.
  (Offset, CadEntity?)? _seen;

  /// The point of what is seen at [screen], or of the plane where that is
  /// nothing.
  Offset _look3d(CadLens lens, Offset screen) {
    final e = lens.entityAt(screen, pickRadius);
    final hit = e == null
        ? null
        : lens.pick(screen, reach: pickRadius, lines: true)?.point;
    final at = hit == null ? toWorld(screen) : Offset(hit.x, hit.y);
    _seen = (at, e);
    return at;
  }

  /// [_pointerAt] while a point is wanted: the snap, how high it is and
  /// where on the screen.
  ({
    Offset world,
    Offset? snap,
    CadOsnapMode? mode,
    Offset? mark,
    double height,
  })
  _snapInSpace(CadLens lens, Offset screen) {
    final own = _command?.inSpace ?? false;
    // Whether what it snaps to says how high the point is.
    final first = own || _basePoint == null;
    final from = own ? _command?.baseInSpace : null;
    var height = from?.z ?? (first ? _command?.restHeight ?? 0 : _height);
    final once = _snapOnce;
    final off = once != null && once.mode == null;
    final only = once?.mode;
    final reach = snapRadius;
    final hit = lens.pick(screen, reach: reach, lines: true);
    Offset? snap, mark;
    CadOsnapMode? mode;
    if (hit?.line case (final a, final b) when !off) {
      // Which height a point of the line has, of all those above it.
      double heightAt(Offset p) {
        var best = hit!.point.z;
        var near = double.infinity;
        for (final e in [a, b]) {
          if ((e.x - p.dx).abs() + (e.y - p.dy).abs() >
              1e-6 * (1 + p.distance)) {
            continue;
          }
          final d = (lens.project(e) - screen).distance;
          if (d < near) (best, near) = (e.z, d);
        }
        return best;
      }

      if (hit!.item.ofPart) {
        final modes = only != null
            ? {only}
            : osnapOn
            ? osnapModes
            : const <CadOsnapMode>{};
        // The pieces of a round edge have no ends of their own: its middle
        // counts, wherever on it the pointer is.
        final round = lens.circleOf(hit);
        if (round != null && modes.contains(CadOsnapMode.center)) {
          final p = round.center;
          _keepCenter(round);
          (snap, mode) = (Offset(p.x, p.y), CadOsnapMode.center);
          mark = lens.project(p);
          if (first) height = p.z;
        }
        var near = reach;
        for (final (m, p) in [
          for (final p in round?.ends ?? [a, b]) (CadOsnapMode.endpoint, p),
          if (round == null) (CadOsnapMode.midpoint, (a + b) * 0.5),
        ]) {
          final at = lens.project(p);
          final d = (at - screen).distance;
          if (!modes.contains(m) || d > near) continue;
          near = d;
          (snap, mode, mark) = (Offset(p.x, p.y), m, at);
          if (first) height = p.z;
        }
      } else {
        final (s, m) = _snapAt(Offset(hit.point.x, hit.point.y));
        if (s != null) {
          final z = heightAt(s);
          final at = lens.project(CadVec3(s.dx, s.dy, z));
          // Lines that run away from the eye look short.
          if ((at - screen).distance <= reach * 1.5) {
            (snap, mode, mark) = (s, m, at);
            if (first) height = z;
          }
        }
      }
    } else if (hit?.item.primitive is CadScanSkin && first && !off) {
      // On the surface, and not on the one point that is nearest.
      final on = surfaceOf(hit!)?.$1 ?? hit.point;
      if (only == null ? osnapOn : only == CadOsnapMode.nearest) {
        (snap, mode) = (Offset(on.x, on.y), CadOsnapMode.nearest);
        mark = lens.project(on);
        height = on.z;
      } else if (from == null) {
        height = on.z;
      }
    } else if (hit?.normal case final n?
        when first && from == null && n.z.abs() > 0.999) {
      // On top of something level.
      height = hit!.point.z;
    }
    // From the edge of a hole into its middle, where nothing is drawn.
    if (!off &&
        _centersOf == contentVersion &&
        (only == null
            ? osnapOn && osnapModes.contains(CadOsnapMode.center)
            : only == CadOsnapMode.center)) {
      var near = reach;
      for (final CadSceneCircle(center: p) in _centers) {
        final at = lens.project(p);
        final d = (at - screen).distance;
        if (d > near) continue;
        near = d;
        (snap, mode, mark) = (Offset(p.x, p.y), CadOsnapMode.center, at);
        if (first) height = p.z;
      }
    }
    final world = lens.onPlane(screen, height) ?? toWorld(screen);
    // What nothing is drawn at, such as the middle of a circle. Among parts
    // that could be anything above or below.
    if (snap == null && !off && hit?.item.ofPart != true && !lens.hasParts) {
      final (s, m) = _snapAt(world);
      if (s != null) {
        (snap, mode) = (s, m);
        mark = lens.project(CadVec3(s.dx, s.dy, height));
      }
    }
    return (world: world, snap: snap, mode: mode, mark: mark, height: height);
  }

  /// The middles of the round edges last pointed at in space, and the
  /// [contentVersion] they are of. More than one, because on the way into a
  /// hole the pointer also crosses its far edge, or what is behind it.
  final _centers = <CadSceneCircle>[];
  int? _centersOf;

  void _keepCenter(CadSceneCircle c) {
    if (_centersOf != contentVersion) _centers.clear();
    _centersOf = contentVersion;
    _centers
      ..removeWhere(
        (o) => (o.center - c.center).length < 1e-6 * (1 + c.center.length),
      )
      ..add(c);
    if (_centers.length > 4) _centers.removeAt(0);
  }

  /// The direction [angle] of the drawing at [at], on the screen.
  Offset directionOnScreen(Offset at, double angle) {
    if (_lens == null) {
      final a = angle + rotation;
      return Offset(math.cos(a), -math.sin(a));
    }
    final by = Offset(math.cos(angle), math.sin(angle)) * (20 / scale);
    final d = toScreen(at + by) - toScreen(at);
    return d.distance == 0 ? const Offset(1, 0) : d / d.distance;
  }

  Offset _center = Offset.zero;
  double _scale = 1;
  Size _viewport = Size.zero;
  bool _fitPending = true;

  /// Point shown at the middle of the view.
  Offset get center => _inside == null ? _center : _fromSheet(_center);

  /// Screen pixels per drawing unit.
  double get scale => _lens?.scale ?? _scale * (_inside?.scale ?? 1);

  /// How far the drawing is turned on the screen, counter-clockwise: only
  /// in a viewport whose view is twisted.
  double get rotation => _inside?.twist ?? 0;

  /// [center] and [scale] of the sheet round [activeViewport].
  Offset get sheetCenter => _center;
  double get sheetScale => _scale;

  /// The window of [activeViewport] on the screen.
  Rect? get activeViewportRect {
    final v = _inside;
    if (v == null) return null;
    final b = viewportBounds(v);
    return Rect.fromPoints(
      _sheetToScreen(Offset(b.minX, b.maxY)),
      _sheetToScreen(Offset(b.maxX, b.minY)),
    );
  }

  /// The edge of [activeViewport] on the screen, when it is cut to a shape.
  List<Offset>? get activeViewportShape {
    final v = _inside;
    return v == null || v.boundary == null ? null : viewportOnScreen(v);
  }

  /// The edge of [v], a viewport of the sheet, on the screen.
  List<Offset> viewportOnScreen(CadViewport v) {
    final ring = viewportOutline(v);
    return [
      for (var i = 0; i < ring.length; i += 2)
        _sheetToScreen(Offset(ring[i], ring[i + 1])),
    ];
  }

  Size get viewportSize => _viewport;

  /// Called by the view on layout.
  void attachViewport(Size size) {
    if (size == _viewport && !_fitPending) return;
    _viewport = size;
    if (_fitPending && !size.isEmpty) {
      _fitPending = false;
      _fitNow(_visibleBounds());
    } else if (_fitted case (final bounds, final center, final scale)
        when _center == center && _scale == scale && !size.isEmpty) {
      // A panel beside the drawing opened or closed: still show all of it.
      _fitNow(bounds);
    }
  }

  /// What the view was last fitted to, and as it was then.
  (CadBounds, Offset, double)? _fitted;

  bool _allLayersVisible(CadDisplayList list) {
    for (final l in list.layers) {
      if (!isLayerVisible(l)) return false;
    }
    return true;
  }

  CadBounds _visibleBounds() {
    final bool Function(String)? include;
    if (_allLayersVisible(_displayList)) {
      include = null;
    } else {
      final cache = <String, bool>{};
      include = (l) => cache[l] ??= isLayerVisible(l);
    }
    final b = CadBounds()
      ..addBounds(_displayList.robustBounds(include: include));
    if (_onSheet) {
      if (paper case final paper?) b.addBounds(paper.sheet);
    }
    // Everything hidden: fit what there is rather than nothing.
    return b.isEmpty ? _displayList.robustBounds() : b;
  }

  /// Zooms to show the whole drawing's visible layers (ignoring far
  /// outliers). In a viewport the model is fitted to it, unless its view is
  /// locked.
  void zoomExtents() {
    _keepView();
    if (_mover case final lens?) return lens.zoomExtents();
    final v = _inside;
    if (v == null || v.locked) {
      _fitNow(_sheetBounds());
    } else if (isViewportTilted) {
      if (viewportFitted(v) case final next?) _look(next);
    } else {
      final model = _visibleBounds();
      if (!model.isEmpty) _fitInside(v, _onSheetIn(v, model), _margin);
    }
    _viewMoved();
  }

  /// How much of the view what is zoomed to takes up.
  static const _margin = 0.92;

  /// The box on the sheet round the box [model] as [v] shows it.
  static CadBounds _onSheetIn(CadViewport v, CadBounds model) {
    final b = CadBounds();
    for (final x in [model.minX, model.maxX]) {
      for (final y in [model.minY, model.maxY]) {
        final (sx, sy) = modelToSheet(v, x, y);
        b.add(sx, sy);
      }
    }
    return b;
  }

  /// Zooms to show the selected objects: see [zoomToObjects].
  bool zoomToSelection() => zoomToObjects(_selection);

  /// Zooms to show [es], in the plan, the viewport being worked in or the
  /// turned view. A single point only moves to the middle. False when none
  /// of them shows.
  bool zoomToObjects(Iterable<CadEntity> es) {
    if (_viewport.isEmpty) return false;
    if (_mover case final lens?) {
      if (lens.boxOf(es) == null) return false;
      _keepView();
      lens.zoomTo(es);
      return true;
    }
    final v = _inside;
    var b = CadBounds();
    if (isViewportTilted) {
      if (_lens?.boxOf(es) case CadBox(:final low, :final high)?) {
        for (final x in [low.x, high.x]) {
          for (final y in [low.y, high.y]) {
            for (final z in [low.z, high.z]) {
              final at = v!.toSheet(CadVec3(x, y, z));
              b.add(at.x, at.y);
            }
          }
        }
      }
    } else {
      for (final e in es) {
        if (_pick.boundsOf(e) case final of?) b.addBounds(of);
      }
      if (v != null && !b.isEmpty) b = _onSheetIn(v, b);
    }
    if (b.isEmpty) return false;
    _keepView();
    final within = v != null && !v.locked;
    if (b.width == 0 && b.height == 0) {
      // No size to go by: as much round it as shows now.
      final w = within ? v.width : _viewport.width / _scale;
      final h = within ? v.height : _viewport.height / _scale;
      final x = b.minX, y = b.minY;
      b
        ..add(x - w * _margin / 2, y - h * _margin / 2)
        ..add(x + w * _margin / 2, y + h * _margin / 2);
    }
    if (within) {
      _fitInside(v, b, _margin);
    } else {
      _fitNow(b);
    }
    notifyListeners();
    return true;
  }

  /// Views [zoomPrevious] goes back through: those before zooming to the
  /// extents, to a window, to the selection or by a typed scale. The viewport
  /// is the one being worked in, as it was. Of a drawing turned in space it
  /// is the camera that counts.
  final _views = <(CadSpace, Offset, double, CadViewport?, OrbitCamera?)>[];

  void _keepView() {
    if (_viewport.isEmpty) return;
    final camera = _mover?.camera;
    if (_views.lastOrNull
        case (final space, final center, final scale, final v, final seen)
        when space == _space &&
            center == _center &&
            scale == _scale &&
            identical(seen, camera) &&
            _sameView(v, _inside)) {
      return;
    }
    _views.add((_space, _center, _scale, _inside, camera));
    if (_views.length > 10) _views.removeAt(0);
  }

  static bool _sameView(CadViewport? a, CadViewport? b) =>
      identical(a, b) ||
      a != null &&
          b != null &&
          a.viewCenter == b.viewCenter &&
          a.viewDirection == b.viewDirection &&
          a.viewHeight == b.viewHeight;

  bool _isOfThisView(
    (CadSpace, Offset, double, CadViewport?, OrbitCamera?) e,
  ) =>
      e.$1 == _space &&
      (e.$4 == null) == (_inside == null) &&
      (e.$5 == null) == (_mover == null);

  /// Goes back to the view before the last zoom to the extents, to a window,
  /// to the selection or by a typed scale. False when there was none.
  bool zoomPrevious() {
    final v = _inside;
    _views.removeWhere((e) => !_isOfThisView(e));
    if (_views.isEmpty) return false;
    final (_, center, scale, was, camera) = _views.removeLast();
    if (camera != null) {
      _lens!.camera = camera;
      return true;
    }
    _center = center;
    _scale = scale;
    if (v != null && was != null && !v.locked && !_sameView(was, v)) {
      _look(
        copyViewport(
          v,
          viewCenter: was.viewCenter,
          viewHeight: was.viewHeight,
          viewTarget: was.viewTarget,
          viewDirection: was.viewDirection,
          twist: was.twist,
        ),
      );
    }
    _viewMoved();
    return true;
  }

  CadBounds _sheetBounds() {
    final v = _inside;
    if (v == null) return _visibleBounds();
    final b = CadBounds()
      ..addBounds(sheetList.robustBounds(include: isLayerVisible))
      ..addBounds(viewportBounds(v));
    if (paper case final paper?) b.addBounds(paper.sheet);
    return b;
  }

  /// Makes what [v] shows in the box [b] of the sheet fill its window.
  void _fitInside(CadViewport v, CadBounds b, double margin) {
    final by = math.min(
      v.width / math.max(b.width, 1e-9 * v.width),
      v.height / math.max(b.height, 1e-9 * v.height),
    );
    final x = (b.minX + b.maxX) / 2, y = (b.minY + b.maxY) / 2;
    final centred = panViewport(v, v.center.x - x, v.center.y - y);
    _look(scaleViewport(centred, v.scale * by * margin));
  }

  /// Zooms in (factor > 1) or out about the middle of the view, or of the
  /// viewport being worked in.
  void zoomBy(double factor) => zoomAt(
    activeViewportRect?.center ??
        Offset(_viewport.width / 2, _viewport.height / 2),
    factor,
  );

  /// Zooms so the screen rectangle [rect] fills the view.
  void zoomToRect(Rect rect) {
    if (rect.width < 4 || rect.height < 4 || _viewport.isEmpty) return;
    _keepView();
    if (_mover case final lens?) return lens.zoomToRect(rect);
    final a = _toSheet(rect.topLeft), b = _toSheet(rect.bottomRight);
    final box = CadBounds()
      ..add(a.dx, a.dy)
      ..add(b.dx, b.dy);
    final v = _inside;
    if (v != null && !v.locked) {
      _fitInside(v, box, 1);
      return;
    }
    _center = Offset((box.minX + box.maxX) / 2, (box.minY + box.maxY) / 2);
    _scale = math.min(
      _viewport.width / box.width,
      _viewport.height / box.height,
    );
    _viewMoved();
  }

  void _fitNow(CadBounds b) {
    if (b.isEmpty || _viewport.isEmpty) {
      _center = Offset.zero;
      _scale = 1;
      return;
    }
    _center = Offset((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
    final w = math.max(b.width, 1e-9), h = math.max(b.height, 1e-9);
    _scale = math.min(_viewport.width / w, _viewport.height / h) * _margin;
    _fitted = (b, _center, _scale);
  }

  Offset _sheetToScreen(Offset p) => Offset(
    (p.dx - _center.dx) * _scale + _viewport.width / 2,
    -(p.dy - _center.dy) * _scale + _viewport.height / 2,
  );

  Offset _toSheet(Offset screen) => Offset(
    (screen.dx - _viewport.width / 2) / _scale + _center.dx,
    -(screen.dy - _viewport.height / 2) / _scale + _center.dy,
  );

  Offset _fromSheet(Offset p) {
    final (x, y) = sheetToModel(_inside!, p.dx, p.dy);
    return Offset(x, y);
  }

  /// Where [wcs] is on the screen, at [height] or that of the points
  /// clicked now.
  Offset toScreen(Offset wcs, {double? height}) {
    if (_lens case final lens?) {
      return lens.project(CadVec3(wcs.dx, wcs.dy, height ?? _height));
    }
    final v = _inside;
    if (v == null) return _sheetToScreen(wcs);
    final (x, y) = modelToSheet(v, wcs.dx, wcs.dy);
    return _sheetToScreen(Offset(x, y));
  }

  Offset toWorld(Offset screen) {
    if (_lens case final lens?) {
      final p = lens.onPlane(screen, _height) ?? _flat(lens.facing(screen));
      return p;
    }
    return _inside == null ? _toSheet(screen) : _fromSheet(_toSheet(screen));
  }

  static Offset _flat(CadVec3 p) => Offset(p.x, p.y);

  /// The viewport whose view a gesture at [at] changes, rather than that of
  /// the whole sheet. With no [at] it is the one being worked in.
  CadViewport? _viewAt(Offset? at) {
    final v = _inside;
    return v == null || v.locked || at != null && !isInActiveViewport(at)
        ? null
        : v;
  }

  /// Pans by a screen-space delta. [at] is where the drag began: inside the
  /// viewport being worked in it moves what that shows.
  void panBy(Offset delta, {Offset? at}) {
    if (_mover case final lens?) return lens.panBy(delta);
    final dx = delta.dx / _scale, dy = -delta.dy / _scale;
    if (_viewAt(at) case final v?) {
      _look(panViewport(v, dx, dy));
      return;
    }
    _center -= Offset(dx, dy);
    _viewMoved();
  }

  /// Shows [center] in the middle, at [scale] pixels per drawing unit.
  void lookAt(Offset center, double scale) {
    if (_inside != null) return;
    _fitPending = false;
    _center = center;
    _scale = scale.clamp(1e-12, 1e12);
    _viewMoved();
  }

  /// Zooms by [factor] keeping the point under [focus] fixed.
  void zoomAt(Offset focus, double factor) {
    if (_mover case final lens?) return lens.zoomAt(focus, factor);
    final before = _toSheet(focus);
    if (_viewAt(focus) case final v?) {
      final to = (v.scale * factor).clamp(1e-12, 1e12);
      _look(zoomViewport(v, before.dx, before.dy, to / v.scale));
      return;
    }
    _scale = (_scale * factor).clamp(1e-12, 1e12);
    final after = _toSheet(focus);
    _center += before - after;
    _viewMoved();
  }

  // --- finding text ---

  bool _finding = false;
  String _findQuery = '';
  int _findIndex = -1;
  int _findRequests = 0;
  List<CadTextMatch> _findMatches = const [];
  (int, String)? _findKey;

  /// Whether the host should show a find bar (`CadFindBar`).
  bool get finding => _finding;

  /// Bumped each time [openFind] is called, for the bar to take focus.
  int get findRequests => _findRequests;

  /// What is being searched for. Setting it marks the matches without
  /// moving the view; [findNext] goes to them.
  String get findQuery => _findQuery;
  set findQuery(String value) {
    if (value == _findQuery) return;
    _findQuery = value;
    _findIndex = -1;
    notifyListeners();
  }

  /// Visible text in the current space that contains [findQuery], while
  /// finding.
  List<CadTextMatch> get findMatches {
    if (!_finding) return const [];
    final key = (_contentVersion, _findQuery);
    if (_findKey != key) {
      _findKey = key;
      _findMatches = findText(
        _displayList,
        _findQuery,
        include: isLayerVisible,
      );
    }
    return _findMatches;
  }

  /// Index in [findMatches] of the match last gone to, or -1.
  int get findIndex => math.min(_findIndex, findMatches.length - 1);

  void openFind() {
    _finding = true;
    _findRequests++;
    notifyListeners();
  }

  void closeFind() {
    if (!_finding) return;
    _finding = false;
    _findIndex = -1;
    _findKey = null;
    _findMatches = const [];
    notifyListeners();
  }

  /// Shows the next match, or the first after the last.
  void findNext() => _findStep(1);

  /// Shows the previous match, or the last before the first.
  void findPrevious() => _findStep(-1);

  void _findStep(int by) {
    final n = findMatches.length;
    if (n == 0) return;
    final at = findIndex;
    _findIndex = at < 0 ? (by > 0 ? 0 : n - 1) : (at + by) % n;
    final m = _findMatches[_findIndex];
    _reveal(m.bounds, m.run.height);
    notifyListeners();
  }

  /// Centres text of [height] in [b], zooming only when it would be too
  /// small to read or too big for the view.
  void _reveal(CadBounds b, double height) {
    if (b.isEmpty || _viewport.isEmpty || !(height > 0)) return;
    final fits = math.min(
      _viewport.width / math.max(b.width, 1e-9),
      _viewport.height / math.max(b.height, 1e-9),
    );
    var at = Offset((b.minX + b.maxX) / 2, (b.minY + b.maxY) / 2);
    if (_inside case var v?) {
      var (x, y) = modelToSheet(v, at.dx, at.dy);
      if (!_windowHolds(v, Offset(x, y)) && !v.locked) {
        _look(v = panViewport(v, v.center.x - x, v.center.y - y));
        (x, y) = (v.center.x, v.center.y);
      }
      at = Offset(x, y);
    }
    _center = at;
    if (height * scale < 9 || scale > fits) {
      _scale *= math.min(18 / height, fits * 0.8) / scale;
    }
  }

  // --- tools, pointer and measuring ---

  CadTool _tool;
  CadTool get tool => _tool;
  set tool(CadTool value) {
    if (value == _tool) return;
    _tool = value;
    _measureFrom = null;
    _measurement = null;
    // Zooming and panning leave a command running.
    if (value == CadTool.measure) _cancelCommand();
    notifyListeners();
  }

  /// The tool Escape returns to.
  CadTool get defaultTool => editable ? CadTool.select : CadTool.pan;

  /// The pointer over the view; notifies on every move without notifying
  /// the controller's own listeners (so hovering doesn't rebuild panels).
  final ValueNotifier<CadPointer?> pointer = ValueNotifier(null);

  CadSnapIndex? _snapIndex;
  CadSnapIndex get _snaps => _snapIndex ??= CadSnapIndex(_displayList);

  /// Snap radius in screen pixels (larger for touch).
  double snapRadius = 10;

  /// Called by the view when the pointer moves to [screen]; null when it
  /// leaves.
  void hover(Offset? screen) {
    if (screen == null || _viewport.isEmpty) {
      pointer.value = null;
      return;
    }
    final p = _pointerAt(screen);
    final now = _dwell(p) ? _pointerAt(screen) : p;
    if (_tool == CadTool.select) _command?.moved(now);
    pointer.value = now;
  }

  // --- object snap tracking ---

  /// Object snap tracking (F11): after the pointer has rested on a snap,
  /// points level with it or straight above or below it lock on.
  bool trackOn = true;

  void toggleTrack() {
    trackOn = !trackOn;
    _forgetTracks();
    notifyListeners();
  }

  /// The points being tracked from. Resting on one again lets it go.
  List<Offset> get trackPoints => List.unmodifiable(_trackPoints);
  final _trackPoints = <Offset>[];

  /// The snap the pointer is on, and since when.
  Offset? _restAt;
  DateTime? _restSince;

  /// How long the pointer rests on a snap to track from it.
  static const trackRest = Duration(milliseconds: 300);

  /// The clock [trackRest] is measured with; tests set their own.
  DateTime Function() clock = DateTime.now;

  void _forgetTracks() {
    _trackPoints.clear();
    _restAt = null;
  }

  /// Notices when the pointer leaves a snap it has rested on. True when
  /// that changed [trackPoints].
  bool _dwell(CadPointer p) {
    final at = switch (p.snapMode) {
      _ when !trackOn => null,
      null ||
      CadOsnapMode.nearest ||
      CadOsnapMode.perpendicular ||
      CadOsnapMode.tangent => null,
      _ => p.snap,
    };
    final left = _restAt;
    if (at == left) return false;
    final since = _restSince, now = clock();
    _restAt = at;
    _restSince = now;
    if (left == null || since == null || now.difference(since) < trackRest) {
      return false;
    }
    if (_trackPoints.remove(left)) return true;
    if (left == _basePoint) return false;
    // As many as AutoCAD keeps.
    if (_trackPoints.length == 7) _trackPoints.removeAt(0);
    _trackPoints.add(left);
    return true;
  }

  /// Where tracking takes [world], which nothing snapped, and along what.
  /// [ruled] is where ortho or polar tracking puts it, on the line from the
  /// base point in [direction].
  (Offset, List<CadTrack>)? _tracked(
    Offset world,
    Offset? ruled,
    Offset direction,
    bool ortho,
  ) {
    final near = 8 / scale;
    final from = ruled == null || !ortho ? world : ruled;
    final lines = <(double, CadTrack, Offset)>[];
    for (final p in _trackPoints) {
      final d = from - p;
      for (final (off, on, dir) in [
        (d.dy.abs(), Offset(from.dx, p.dy), Offset(d.dx.sign, 0)),
        (d.dx.abs(), Offset(p.dx, from.dy), Offset(0, d.dy.sign)),
      ]) {
        if (off <= near && dir != Offset.zero) {
          lines.add((off, (from: p, direction: dir), on));
        }
      }
    }
    lines.sort((a, b) => a.$1.compareTo(b.$1));
    if (ruled != null) {
      for (final (_, line, _) in lines) {
        final at = _cross(ruled, direction, line.from, line.direction);
        if (at != null && (at - from).distance <= near * 1.5) {
          return (at, [line]);
        }
      }
      return null;
    }
    final first = lines.firstOrNull;
    if (first == null) return null;
    for (final (_, line, _) in lines.skip(1)) {
      final a = first.$2;
      final at = _cross(a.from, a.direction, line.from, line.direction);
      if (at != null && line.from != a.from) return (at, [a, line]);
    }
    return (first.$3, [first.$2]);
  }

  static Offset? _cross(Offset p, Offset u, Offset q, Offset v) {
    final det = u.dx * v.dy - u.dy * v.dx;
    if (det.abs() < 1e-6) return null;
    final d = q - p;
    return p + u * ((d.dx * v.dy - d.dy * v.dx) / det);
  }

  // --- a snap for one point ---

  /// The snap asked for by name for the next point only; a null mode is
  /// none at all.
  ({CadOsnapMode? mode})? _snapOnce;

  /// Whether a click gives a point now, so that a snap can be chosen for it.
  bool get takesPoint => _wantsPoint;

  /// Uses only [mode] for the next point, or no snap when null.
  void snapOnce(CadOsnapMode? mode) {
    _snapOnce = (mode: mode);
    notifyListeners();
  }

  /// Whether ZOOM waits for a window or one of its options, perhaps while
  /// another command waits for it.
  bool get _zooming => _tool == CadTool.zoomWindow;

  /// The name of what waits for an answer: ZOOM, the running command or DIST.
  /// Null when nothing does. ZOOM and DIST are tools and no [command], but
  /// ask and take options just the same.
  String? get commandName => _zooming
      ? 'ZOOM'
      : _command?.name ?? (_tool == CadTool.measure ? 'DIST' : null);

  /// What [commandName] asks for, with the snap chosen for the next point.
  String? get commandPrompt {
    if (_calculating) return strings.promptExpression;
    if (_zooming) return strings.promptZoom;
    if (_command == null && _tool == CadTool.measure) {
      return _measureFrom == null
          ? strings.promptFirstPoint
          : strings.promptSecondPoint;
    }
    final prompt = _command?.prompt;
    return switch (_snapOnce) {
      null => prompt,
      (mode: final m?) => '$prompt (${osnapLabel(m, strings)})',
      _ => '$prompt (${strings.osnapNone})',
    };
  }

  /// Chooses the snap called [typed]: its first three letters or more, or
  /// its translated name.
  bool _typedSnap(String typed) {
    if (!_wantsPoint) return false;
    final t = typed.toUpperCase();
    if (t == 'NON' || t == 'NONE' || t == strings.osnapNone.toUpperCase()) {
      snapOnce(null);
      return true;
    }
    for (final m in CadOsnapMode.values) {
      if (t.length >= 3 && m.label.toUpperCase().startsWith(t) ||
          osnapLabel(m, strings).toUpperCase() == t) {
        snapOnce(m);
        return true;
      }
    }
    return false;
  }

  /// Where a click at [screen] gives a point, or null (saying so) when the
  /// snap asked for isn't there.
  Offset? _clicked(Offset screen) {
    final p = _pointerAt(screen);
    final m = _snapOnce?.mode;
    if (m != null && p.snap == null) {
      note(strings.noteNoSnap(osnapLabel(m, strings)));
      return null;
    }
    if (_command?.hold != null) {
      if (p.held == null) {
        note(strings.noteSeenFromEdge);
        return null;
      }
      _height = p.height;
    } else if (_lens case final lens?) {
      if (p.snap == null && lens.onPlane(screen, p.height) == null) {
        note(strings.noteSeenFromEdge);
        return null;
      }
      _height = p.height;
    }
    return p.point;
  }

  void _pointGiven() {
    _snapOnce = null;
    _forgetTracks();
  }

  /// Whether the pointer should snap: measuring, or a command that wants
  /// a point.
  bool get _wantsPoint =>
      _tool == CadTool.measure ||
      _gripDrag != null ||
      (_command != null &&
          _tool == CadTool.select &&
          !_command!.selecting &&
          !_command!.picksObjects &&
          !_command!.picksInside &&
          !_command!.picksSurface);

  /// Where ortho and perpendicular measure from.
  Offset? get _basePoint {
    final g = _gripDrag;
    if (g != null) return Offset(g.$2.x, g.$2.y);
    return _tool == CadTool.measure ? _measureFrom : _command?.base;
  }

  CadPointer _pointerAt(Offset screen) {
    final lens = _lens;
    if (lens != null && _tool == CadTool.measure) {
      final spot = _spotAt(lens, screen);
      final at = spot?.at, mode = spot?.mode;
      final flat = at == null ? toWorld(screen) : Offset(at.x, at.y);
      return CadPointer(
        flat,
        snap: mode == null ? null : flat,
        snapMode: mode,
        mark: mode == null ? null : lens.project(at!),
        screen: screen,
        height: at?.z ?? 0,
        spot: spot,
      );
    }
    if (lens != null && (_command?.picksSurface ?? false)) {
      final at = lens.pick(screen, reach: pickRadius)?.point;
      return CadPointer(
        at == null ? toWorld(screen) : Offset(at.x, at.y),
        screen: screen,
        height: at?.z ?? 0,
        aim: at,
      );
    }
    if (_wantsPoint) {
      final seen = lens == null ? null : _snapInSpace(lens, screen);
      final world = seen?.world ?? toWorld(screen);
      final (snap, mode) = !(_command?.snaps ?? true)
          ? (null, null)
          : seen == null
          ? _snapAt(world)
          : (seen.snap, seen.mode);
      if (_command?.hold case final hold?) {
        var to = snap == null
            ? null
            : hold.nearest(CadVec3(snap.dx, snap.dy, seen?.height ?? 0));
        // By a handle things stay at the pointer, whatever they pass in
        // front of, unless a snap was asked for.
        if (to != null &&
            lens != null &&
            _snapOnce == null &&
            _command!.byHandle &&
            (lens.project(to) - screen).distance > 2 * snapRadius) {
          to = null;
        }
        final at = to ?? hold.under(lens, screen, world);
        return CadPointer(
          world,
          snap: to == null ? null : snap,
          snapMode: to == null ? null : mode,
          screen: seen == null ? null : screen,
          mark: to == null ? null : seen?.mark,
          handle: _handleAt(screen),
          held: at == null ? null : Offset(at.x, at.y),
          height: at?.z ?? seen?.height ?? 0,
        );
      }
      Offset? ortho;
      double? polar;
      var direction = Offset.zero;
      var tracks = const <CadTrack>[];
      final base = _basePoint;
      if (_snapOnce?.mode != null) {
        // That or nothing.
      } else if (snap == null && base != null && world != base) {
        final d = world - base;
        if (orthoOn) {
          ortho = d.dx.abs() >= d.dy.abs()
              ? Offset(world.dx, base.dy)
              : Offset(base.dx, world.dy);
          direction = d.dx.abs() >= d.dy.abs()
              ? const Offset(1, 0)
              : const Offset(0, 1);
        } else if (polarOn) {
          // Within a few pixels of a polar ray: slide along it.
          final step = polarIncrement;
          final a = math.atan2(d.dy, d.dx);
          final ray = (a / step).round() * step;
          final dir = Offset(math.cos(ray), math.sin(ray));
          final along = d.dx * dir.dx + d.dy * dir.dy;
          final off = (d - dir * along).distance * scale;
          if (along > 0 && off <= 8) {
            ortho = base + dir * along;
            polar = ray;
            direction = dir;
          }
        }
      }
      if (snap == null && _snapOnce == null && _trackPoints.isNotEmpty) {
        final t = _tracked(world, ortho, direction, polar == null);
        if (t != null) (ortho, tracks) = t;
      }
      if (snap == null && ortho == null && gridSnapOn) {
        final g = gridSpacing;
        ortho = Offset(
          (world.dx / g).roundToDouble() * g,
          (world.dy / g).roundToDouble() * g,
        );
      }
      return CadPointer(
        world,
        snap: snap,
        snapMode: mode,
        ortho: ortho,
        polarAngle: polar,
        tracks: tracks,
        screen: seen == null ? null : screen,
        mark: seen?.mark,
        height: seen?.height ?? 0,
        handle: lens == null ? null : _handleAt(screen),
      );
    }
    final spot = lens == null ? null : screen;
    if (!editable || _tool != CadTool.select || placingSelection) {
      return CadPointer(toWorld(screen), screen: spot);
    }
    final world = lens == null ? toWorld(screen) : _look3d(lens, screen);
    final handle = _command == null ? _handleAt(screen) : null;
    final grip = _command == null && handle == null ? gripAt(screen) : null;
    return CadPointer(
      world,
      grip: grip,
      hover: grip == null && handle == null ? entityAt(world) : null,
      handle: handle,
      screen: spot,
    );
  }

  (Offset?, CadOsnapMode?) _snapAt(Offset world) {
    if (scale <= 0) return (null, null);
    final r = snapRadius / scale;
    final once = _snapOnce;
    if (once != null && once.mode == null) return (null, null);
    final only = once?.mode;
    if (osnapOn || only != null) {
      final base = _basePoint;
      final hit = _osnap.find(
        world.dx,
        world.dy,
        r,
        modes: only == null ? osnapModes : {only},
        anywhere: only != null,
        include: isLayerVisible,
        from: base == null ? null : (base.dx, base.dy),
      );
      if (hit != null) return (Offset(hit.x, hit.y), hit.mode);
      final part = _partSnaps?.find(
        world.dx,
        world.dy,
        r,
        modes: only == null ? osnapModes : {only},
        include: isLayerVisible,
      );
      if (part != null) return (Offset(part.x, part.y), part.mode);
    }
    if (only != null) return (null, null);
    // Geometry seen through layout viewports (and anything the object
    // snaps don't cover) snaps to drawn vertices.
    if (osnapOn || _tool == CadTool.measure) {
      final p = _snaps.nearest(world.dx, world.dy, r, include: isLayerVisible);
      if (p != null) return (Offset(p.x, p.y), null);
    }
    return (null, null);
  }

  /// Where a tap at [screen] lands, with snaps and ortho applied.
  Offset pointFor(Offset screen) => _pointerAt(screen).point;

  /// What a click at [screen] measures in space: a point of a line, a line,
  /// the middle of a round edge, a face, or a point of the ground where
  /// nothing is seen. Null where even that isn't.
  CadMeasureSpot? _spotAt(CadLens lens, Offset screen) {
    final hit = lens.pick(screen, reach: snapRadius, lines: true);
    CadMeasureSpot middle(CadSceneCircle c, CadSceneHit? hit) => CadMeasureSpot(
      c.center,
      hit: hit,
      mode: CadOsnapMode.center,
      radius: c.radius,
      isWhole: c.ends.isEmpty,
    );

    final line = hit?.line;
    final round = line == null ? null : lens.circleOf(hit!);
    if (round != null) _keepCenter(round);
    var near = snapRadius;
    CadMeasureSpot? found;
    if (line case (final a, final b)) {
      for (final (m, p) in [
        for (final p in round?.ends ?? [a, b]) (CadOsnapMode.endpoint, p),
        if (round == null) (CadOsnapMode.midpoint, (a + b) * 0.5),
      ]) {
        final d = (lens.project(p) - screen).distance;
        if (d < near) (found, near) = (CadMeasureSpot(p, hit: hit, mode: m), d);
      }
    }
    if (_centersOf == contentVersion) {
      for (final c in _centers) {
        final d = (lens.project(c.center) - screen).distance;
        if (d < near) (found, near) = (middle(c, hit), d);
      }
    }
    if (found != null) return found;
    if (hit == null) {
      final p = lens.onPlane(screen, 0);
      return p == null ? null : CadMeasureSpot(CadVec3(p.dx, p.dy));
    }
    if (round != null) return middle(round, hit);
    if (line case (final a, final b)) {
      // A piece of a curve is no edge.
      return switch (hit.item.primitive) {
        CadStroke(:final arcs?) when arcs.isNotEmpty => CadMeasureSpot(
          hit.point,
          hit: hit,
        ),
        _ => CadMeasureSpot(
          hit.point,
          hit: hit,
          surface: CadGaugeLine(a, b),
          edge: line,
        ),
      };
    }
    return switch (lens.faceOf(hit)) {
      final CadSceneFlat f => CadMeasureSpot(
        hit.point,
        hit: hit,
        surface: CadGaugePlane(hit.point, hit.normal ?? f.normal),
        face: f,
      ),
      final CadSceneCylinder f => CadMeasureSpot(
        hit.point,
        hit: hit,
        surface: CadGaugeLine(
          f.center - f.axis * (f.length / 2),
          f.center + f.axis * (f.length / 2),
        ),
        face: f,
        radius: f.radius,
        isWhole: f.sweep > math.pi * 0.98,
      ),
      null => CadMeasureSpot(hit.point, hit: hit),
    };
  }

  void _measureInSpace(CadLens lens, Offset screen) {
    final spot = _spotAt(lens, screen)?.withSurface();
    if (spot == null) return note(strings.noteSeenFromEdge);
    final from = _measuredFrom;
    if (_measureFrom == null || from == null) {
      _measureFrom = Offset(spot.at.x, spot.at.y);
      _measurement = null;
      _height = spot.at.z;
      _measuredFrom = spot;
      if (spotText(spot) case final text?) _log(text);
      return;
    }
    final done = _measurement = CadMeasurement.between(from, spot);
    _measureFrom = null;
    _log(measurementText(done));
  }

  /// What the first click of a measurement in space was on, while the second
  /// is to come.
  CadMeasureSpot? get measuredFrom =>
      _measureFrom == null ? null : _measuredFrom;
  CadMeasureSpot? _measuredFrom;

  /// What [spot] measures by itself, in words: the length of an edge, or how
  /// large something round is. Null for the rest.
  String? spotText(CadMeasureSpot spot) {
    if (spot.edge case (final a, final b)) {
      return strings.noteLength(formatMeasurement((b - a).length));
    }
    final r = spot.radius;
    if (r == null) return null;
    return spot.isWhole
        ? 'Ø ${formatMeasurement(r * 2)}'
        : 'R ${formatMeasurement(r)}';
  }

  /// [m] in words: in space along each axis too, and how far apart the
  /// surfaces are.
  String measurementText(CadMeasurement m) {
    String along(double d) => formatMeasurement(d.abs(), like: m.distance);
    final angle = m.angle;
    final parts = [
      if (angle != null) '∠ ${formatAngle(angle * 180 / math.pi)}',
      if (m.isApart) formatMeasurement(m.distance),
      if (!m.isApart)
        ...[]
      else if (_lens == null)
        formatAngle(m.angleDegrees)
      else ...[
        'ΔX ${along(m.dx)}',
        'ΔY ${along(m.dy)}',
        'ΔZ ${along(m.dz)}',
        if (m.gap case final gap?) strings.measureGap(formatMeasurement(gap)),
      ],
    ];
    return parts.join('  ·  ');
  }

  Offset? _measureFrom;
  CadMeasurement? _measurement;

  /// First point of a measurement in progress (waiting for the second).
  Offset? get measureFrom => _measureFrom;

  /// The last completed measurement.
  CadMeasurement? get measurement => _measurement;

  /// Called by the view on a tap at [screen] while measuring.
  void measureTap(Offset screen) {
    if (_lens case final lens?) {
      _measureInSpace(lens, screen);
      _pointGiven();
      return notifyListeners();
    }
    final p = _clicked(screen);
    if (p == null) return;
    _pointGiven();
    if (_measureFrom == null) {
      _measureFrom = p;
      _measurement = null;
    } else {
      _measurement = CadMeasurement(_measureFrom!, p);
      _measureFrom = null;
    }
    notifyListeners();
  }

  /// Escape: cancels the command, then drops the measurement, then the
  /// selection, then returns to the default tool.
  void cancel() {
    if (_gripDrag != null) {
      _gripDrag = null;
      notifyListeners();
    } else if (_calculating) {
      // Back from calculating to the command.
      _calculating = false;
      notifyListeners();
    } else if (_command != null &&
        (_tool == CadTool.zoomWindow || _tool == CadTool.pan)) {
      // Back from zooming to the command.
      tool = CadTool.select;
    } else if (_command != null) {
      _cancelCommand();
      notifyListeners();
    } else if (placingSelection) {
      _endPicking();
      notifyListeners();
    } else if (_measureFrom != null || _measurement != null) {
      _measureFrom = null;
      _measurement = null;
      notifyListeners();
    } else if (_selection.isNotEmpty) {
      clearSelection();
    } else if (_tool == defaultTool && _inside != null) {
      leaveViewport();
    } else {
      tool = defaultTool;
    }
  }

  // --- editing ---

  /// Undo history of this drawing's edits. Give it to another controller for
  /// a second view of the drawing.
  CadEditSession get session {
    // Every edit gets here first, so this is the view that makes it.
    _editor[_session] = this;
    return _session;
  }

  final CadEditSession _session;

  /// The view that made the latest change of each session.
  static final _editor = Expando<CadViewController>();

  /// How far the scans are from the parts, which they are coloured by, until
  /// the drawing changes.
  CadScanComparison? get comparison => _comparison;
  CadScanComparison? _comparison;
  set comparison(CadScanComparison? to) {
    if (identical(to, _comparison)) return;
    _comparison?.hide();
    _comparison = to?..show();
    notifyListeners();
  }

  /// Another view has changed the drawing.
  void _editedElsewhere() {
    // The command or drag may hold objects that are gone now.
    _cancelCommand();
    _gripDrag = null;
    final added = {
      for (final MapEntry(:key, :value) in drawing.images.entries)
        if (!_knownImages.contains(key)) key: value,
    };
    if (added.isEmpty) return;
    _knownImages.addAll(added.keys);
    _images.addAll({for (final file in added.keys) file: null});
    _decodeImages(added);
  }

  void _edited() {
    comparison = null;
    final editor = _editor[_session];
    if (editor != this) _editedElsewhere();
    try {
      _follow();
    } finally {
      _editor[_session] = editor;
    }
  }

  void _follow() {
    if (editable) _layerVisible.clear();
    _layerLocked.clear();
    _usedLayers = null;
    if (session.lastLayerChange?.renamedBlock case (final from, final to)) {
      _followBlockName(from, to);
    }
    if (_space is CadBlockSpace && editedBlock == null) {
      // Undo took away the block being edited.
      closeBlock();
      return;
    }
    _followSpace();
    final sameLists = _followInside();
    final layerChange = session.lastLayerChange;
    // What takes the place of a hidden object is hidden too. The old ones
    // stay in the set, for undo.
    if (_hidden.isNotEmpty) {
      _hidden = Set.identity()
        ..addAll(_hidden)
        ..addAll([
          for (final MapEntry(:key, :value) in [
            ...?layerChange?.replaced.entries,
            ...session.lastFollowed.entries,
          ])
            if (_hidden.contains(key)) value,
        ]);
    }
    if (layerChange case final layers?) {
      if (!layers.redraw) {
        _spaceCacheRev = session.revision;
        _dropUnselectable();
        _contentVersion++;
        _visualVersion++;
        notifyListeners();
        return;
      }
      if (layers.renamed case (final from, final to)
          when _currentLayer?.toUpperCase() == from.toUpperCase()) {
        _currentLayer = to;
      }
      if (layers.current case (view: final view, name: final name)?
          when view == _layerView) {
        _currentLayer = name;
      }
      if (layers.replaced.isNotEmpty) {
        // A command or grip drag may hold entities that are gone now.
        _cancelCommand();
        _gripDrag = null;
        _selection = [for (final e in _selection) layers.replaced[e] ?? e];
        layers.replaced.forEach(_followPrevious);
      }
    }
    final change = session.lastChange;
    if (!sameLists &&
        (change == null ||
            !CadDiagnostics.time(
              'Drawing list, after an edit',
              () => _spliceList(change),
            ))) {
      _rebuildList();
    }
    // A selected hatch may have followed its boundary.
    final followed = session.lastFollowed;
    if (followed.isNotEmpty) {
      _selection = [for (final e in _selection) followed[e] ?? e];
    }
    // Undo may remove selected entities, and edits may move them onto a
    // locked or hidden layer.
    if (layerChange != null) {
      _dropUnselectable();
    } else if (_selection.isNotEmpty) {
      if (change != null &&
          identical(change.list, entities) &&
          followed.isEmpty &&
          _hidden.isEmpty) {
        final removed = change.removed.isEmpty
            ? const <CadEntity>{}
            : (Set<CadEntity>.identity()..addAll(change.removed));
        final added = change.added.isEmpty
            ? const <CadEntity>{}
            : (Set<CadEntity>.identity()..addAll(change.added));
        _selection = [
          for (final e in _selection)
            if (!removed.contains(e) && (!added.contains(e) || isSelectable(e)))
              e,
        ];
      } else {
        _selection = _selection.where(isSelectable).toList();
      }
    }
    if (session.lastLost > 0 && _editor[_session] == this) {
      _log(strings.noteDimsLost(session.lastLost));
    }
    notifyListeners();
  }

  /// Keeps a block open, and what was open before it, under its new name.
  void _followBlockName(String from, String to) {
    final old = CadBlockSpace(from), now = CadBlockSpace(to);
    if (_space == old) _space = now;
    for (final (i, (space, inside, center, scale)) in _outside.indexed) {
      if (space == old) _outside[i] = (now, inside, center, scale);
    }
    if (lastInserted?.toUpperCase() == from.toUpperCase()) lastInserted = to;
  }

  /// Lets go of what a layer change has locked or hidden, so that nothing
  /// goes on to edit it.
  void _dropUnselectable() {
    final keep = _selection.where(isSelectable).toList();
    if (keep.length < _selection.length) {
      _selection = keep;
      _selectionVersion++;
      // Commands select the objects they hold.
      if (!(_command?.selecting ?? true)) _cancelCommand();
    }
    final drag = _gripDrag;
    if (drag != null && !isSelectable(drag.$1)) _gripDrag = null;
  }

  /// Updates the display list for [change] by rebuilding only the
  /// entities it touched, keeping draw order. False when it can't (another
  /// space, viewports), and a full rebuild is needed.
  bool _spliceList(CadEditChange change) {
    if (!identical(change.list, entities)) return false;
    if (change.removed.any((e) => e is CadViewport) ||
        change.added.any((e) => e is CadViewport)) {
      return false;
    }
    final old = _displayList;
    // A mask decides whether the fills after it can go behind everything.
    final changed = [...change.added, ...change.removed];
    if (changed.any((e) => e is CadWipeout) ||
        changed.any(
              (e) =>
                  e is CadHatch ||
                  e is CadImage ||
                  e is CadInsert ||
                  e is CadDimension,
            ) &&
            old.primitives.any((p) => p.color == backgroundColor)) {
      return false;
    }
    final fresh =
        CadDisplayListBuilder(
          drawing,
          hidden: _hidden,
          frozenLayers: _inside?.frozenLayers ?? const [],
          layerLooks: _inside?.layerLooks ?? const {},
        ).buildEntities(
          change.added,
          unitsPerMm: old.unitsPerMm,
          around: change.added.any((e) => e is CadRay) ? old.bounds : null,
        );
    final was = old.primitives;
    final List<CadPrimitive> primitives;
    Map<CadEntity, List<CadPrimitive>>? groups;
    Map<CadEntity, List<CadPrimitive>>? buildGroups() {
      final map = Map<CadEntity, List<CadPrimitive>>.identity();
      for (final p in fresh.primitives) {
        final s = p.source;
        if (s == null) return null;
        (map[s] ??= []).add(p);
      }
      return map;
    }

    final hasBehind =
        (was.isNotEmpty && was.first.behind) ||
        fresh.primitives.any((p) => p.behind);
    final allReplaced =
        change.inPlace && change.added.length == change.list.length;
    if (allReplaced) {
      if (fresh.primitives.any((p) => p.source == null)) return false;
      primitives = fresh.primitives;
    } else if (!hasBehind &&
        change.removed.isEmpty &&
        change.list.length >= change.added.length &&
        _endsWith(change.list, change.added)) {
      if (fresh.primitives.any((p) => p.source == null)) return false;
      primitives = [...was, ...fresh.primitives];
    } else {
      groups = buildGroups();
      if (groups == null) return false;
      final singleSplice =
          !hasBehind &&
              change.inPlace &&
              change.removed.length == 1 &&
              change.added.length == 1
          ? _spliceSingle(was, change.removed.first, groups[change.added.first])
          : null;
      if (singleSplice != null) {
        primitives = singleSplice;
      } else {
        // The old ones are in the order of the entities, those that go behind
        // everything first, so one walk along both puts them together.
        final gone = Set<CadEntity>.identity()
          ..addAll(change.removed)
          ..addAll(change.added);
        primitives = <CadPrimitive>[];
        var at = 0;
        for (final behind in hasBehind ? const [true, false] : const [false]) {
          bool isNext() => at < was.length && was[at].behind == behind;
          for (final e in change.list) {
            while (isNext() && !identical(was[at].source, e)) {
              if (!gone.contains(was[at].source)) break;
              at++;
            }
            if (gone.contains(e)) {
              for (final p in groups[e] ?? const <CadPrimitive>[]) {
                if (p.behind == behind) primitives.add(p);
              }
              continue;
            }
            while (isNext() && identical(was[at].source, e)) {
              primitives.add(was[at++]);
            }
          }
          while (isNext() && gone.contains(was[at].source)) {
            at++;
          }
        }
        // Something else is in another order.
        if (at < was.length) return false;
      }
    }
    final layers = {...old.layers, ...fresh.layers}.toList();
    _displayList = CadDisplayList(
      primitives,
      layers: layers,
      unitsPerMm: old.unitsPerMm,
    );
    if (_inside == null &&
        identical(_spaceCacheHidden, _hidden) &&
        _spaceCacheFonts == drawing.fonts.length &&
        _spaceCacheRegen == _regenCount) {
      if (_space is CadModelSpace) {
        // Layouts show model space through viewports, so drop cached sheets.
        _spaceLists.removeWhere((s, _) => s is CadLayoutSpace);
      } else if (_space is CadBlockSpace) {
        _spaceLists.clear();
      }
      _spaceLists[_space] = _displayList;
      _spaceCacheRev = session.revision;
    } else {
      _spaceLists.clear();
    }
    // Other viewports show the model too, and dimensions measure it.
    if (_inside != null &&
        (_showing.length > 1 || _sheetEntities.any(_seesModel))) {
      _rebuildSheet();
    }
    var keptPick = false;
    if (_pickIndex case final pick? when !allReplaced) {
      groups ??= buildGroups();
      if (groups != null) keptPick = pick.apply(change, groups);
    }
    _listChanged(keepPick: keptPick);
    return true;
  }

  static bool _endsWith(List<CadEntity> list, List<CadEntity> tail) {
    final base = list.length - tail.length;
    for (var i = 0; i < tail.length; i++) {
      if (!identical(list[base + i], tail[i])) return false;
    }
    return true;
  }

  /// Replaces [old]'s contiguous slice in [was] with [replacement]. Returns
  /// null when [old] had no primitives in [was] (so its draw position isn't
  /// obvious from [was] alone).
  static List<CadPrimitive>? _spliceSingle(
    List<CadPrimitive> was,
    CadEntity old,
    List<CadPrimitive>? replacement,
  ) {
    var start = -1;
    for (var i = 0; i < was.length; i++) {
      if (identical(was[i].source, old)) {
        start = i;
        break;
      }
    }
    if (start < 0) return null;
    var end = start + 1;
    while (end < was.length && identical(was[end].source, old)) {
      end++;
    }
    final next = replacement ?? const <CadPrimitive>[];
    if (next.length == end - start) {
      final out = List<CadPrimitive>.of(was);
      for (var i = 0; i < next.length; i++) {
        out[start + i] = next[i];
      }
      return out;
    }
    return [...was.sublist(0, start), ...next, ...was.sublist(end)];
  }

  /// The entity list being edited: the current space's, or model space
  /// while working in a viewport.
  List<CadEntity> get entities =>
      _inside == null ? _entitiesOf(_space) : drawing.modelSpace;

  List<CadEntity> _entitiesOf(CadSpace space) => switch (space) {
    CadModelSpace() => session.entitiesOf(null),
    CadLayoutSpace(:final layout) => session.entitiesOf(layout),
    CadBlockSpace(:final name) => drawing.block(name)?.entities ?? [],
  };

  CadPickIndex? _pickIndex;
  CadPickIndex get _pick => _pickIndex ??= CadDiagnostics.time<CadPickIndex>(
    'Index for picking',
    () => CadPickIndex(_displayList),
  );
  CadOsnap? _osnapIndex;
  CadOsnap get _osnap => _osnapIndex ??= CadOsnap(_pick);

  /// Picks and snaps for tests and hosts.
  CadPickIndex get pickIndex => _pick;

  /// Object snap on (F3).
  bool osnapOn = true;

  /// Ortho on (F8): points from a base point go horizontal or vertical.
  bool orthoOn = false;

  /// Running object snap modes.
  Set<CadOsnapMode> osnapModes = {...CadOsnapMode.defaults};

  void toggleOsnap() {
    osnapOn = !osnapOn;
    notifyListeners();
  }

  void toggleOrtho() {
    orthoOn = !orthoOn;
    if (orthoOn) polarOn = false;
    notifyListeners();
  }

  /// Polar tracking (F10): points near a multiple of [polarIncrement]
  /// from the base point lock onto it. Off while ortho is on.
  bool polarOn = true;

  /// Polar tracking step, radians (45°).
  double polarIncrement = math.pi / 4;

  /// [polarIncrement] in degrees.
  double get polarStep => polarIncrement * 180 / math.pi;

  /// Tracks at multiples of [degrees], and turns polar tracking on.
  void setPolarStep(double degrees) {
    polarIncrement = degrees * math.pi / 180;
    polarOn = true;
    orthoOn = false;
    notifyListeners();
  }

  /// Takes the drawing aids (snaps, ortho, tracking, grid) as [other] has
  /// them, for the next drawing opened.
  void copyAidsFrom(CadViewController? other) {
    if (other == null) return;
    osnapOn = other.osnapOn;
    osnapModes = {...other.osnapModes};
    trackOn = other.trackOn;
    orthoOn = other.orthoOn;
    polarOn = other.polarOn;
    polarIncrement = other.polarIncrement;
    _modelGrid = other._modelGrid;
    _sheetGrid = other._sheetGrid;
    gridSnapOn = other.gridSnapOn;
  }

  /// All of these at once, for keeping them between drawings and sessions.
  CadAids get aids => CadAids(
    osnap: osnapOn,
    osnapModes: osnapModes,
    track: trackOn,
    ortho: orthoOn,
    polar: polarOn,
    polarStep: polarStep,
    grid: _modelGrid,
    sheetGrid: _sheetGrid,
    gridSnap: gridSnapOn,
    lineweights: showLineweights,
    modelColor: modelColor,
    sheetColor: sheetColor,
  );
  set aids(CadAids a) {
    if (a == aids) return;
    osnapOn = a.osnap;
    osnapModes = {...a.osnapModes};
    if (a.track != trackOn) {
      trackOn = a.track;
      _forgetTracks();
    }
    orthoOn = a.ortho;
    polarOn = a.polar;
    polarIncrement = a.polarStep * math.pi / 180;
    _modelGrid = a.grid;
    _sheetGrid = a.sheetGrid;
    gridSnapOn = a.gridSnap;
    showLineweights = a.lineweights;
    _setColors(a.modelColor, a.sheetColor);
    notifyListeners();
  }

  void togglePolar() {
    polarOn = !polarOn;
    if (polarOn) orthoOn = false;
    notifyListeners();
  }

  bool _modelGrid = true, _sheetGrid = false;

  /// Grid display (F7). Layouts have their own, off until it is asked for,
  /// so that a sheet looks as it will print.
  bool get gridOn => layout == null ? _modelGrid : _sheetGrid;
  set gridOn(bool on) => layout == null ? _modelGrid = on : _sheetGrid = on;

  /// Snap to the grid (F9) when no object snap applies.
  bool gridSnapOn = false;

  void toggleGrid() {
    gridOn = !gridOn;
    notifyListeners();
  }

  void toggleGridSnap() {
    gridSnapOn = !gridSnapOn;
    notifyListeners();
  }

  /// Grid spacing in drawing units: a round 1, 2 or 5 step at least
  /// 12 pixels apart at the current zoom (AutoCAD's adaptive grid).
  double get gridSpacing {
    if (scale <= 0) return 1;
    final min = 12 / scale;
    final p = math.pow(10, (math.log(min) / math.ln10).floor()).toDouble();
    for (final m in const [1, 2, 5, 10]) {
      if (m * p >= min) return m * p;
    }
    return 10 * p;
  }

  void setOsnapMode(CadOsnapMode m, bool on) {
    osnapModes = {...osnapModes};
    on ? osnapModes.add(m) : osnapModes.remove(m);
    notifyListeners();
  }

  /// Pick box half-size in screen pixels.
  double pickRadius = 5;

  /// The top-level entity at [world] that can be selected, if any.
  CadEntity? entityAt(Offset world) => _entityAt(world, _isPickable);

  /// [entityAt] for a point of the view, also while it is turned in space.
  CadEntity? entityOnScreen(Offset screen) =>
      entityAt(_lens == null ? toWorld(screen) : _look3d(_lens!, screen));

  /// [entityAt], counting locked layers too (for measuring).
  CadEntity? visibleEntityAt(Offset world) => _entityAt(world, null);

  CadEntity? _entityAt(Offset world, bool Function(CadEntity e)? where) {
    if (_lens != null) {
      if (_seen case (final at, final e) when at == world) {
        return e == null || where != null && !where(e) ? null : e;
      }
    }
    return _entityInPlan(world, where);
  }

  CadEntity? _entityInPlan(Offset world, bool Function(CadEntity e)? where) =>
      scale <= 0 || _inside != null && !_isShownInside(world)
      ? null
      : _pick.pick(
          world.dx,
          world.dy,
          pickRadius / scale,
          include: isLayerVisible,
          where: where,
        );

  bool _isShownInside(Offset world) {
    final v = _inside!;
    final (x, y) = modelToSheet(v, world.dx, world.dy);
    return _windowHolds(v, Offset(x, y));
  }

  /// What a window ([crossing]: or crossing) between two drawing points
  /// selects.
  List<CadEntity> entitiesInBox(Offset a, Offset b, {bool crossing = false}) =>
      _pick.select(
        a.dx,
        a.dy,
        b.dx,
        b.dy,
        crossing: crossing,
        include: isLayerVisible,
        where: _isPickable,
      );

  List<CadEntity> _selection = [];
  int _selectionVersion = 0;

  /// Bumped when the selection or the entities it shows change.
  int get selectionVersion => _selectionVersion;

  (int, CadDisplayList, CadBox?)? _selectionBox;

  /// The box round the selection in space, or null when it shows nothing.
  CadBox? get selectionBounds {
    final list = displayList;
    if (_selectionBox case (final version, final of, final box)
        when version == _selectionVersion && identical(of, list)) {
      return box;
    }
    var box = _lens?.boxOf(_selection);
    if (_lens == null && _selection.isNotEmpty) {
      final scene = CadScene.from(
        CadDisplayListBuilder(
          drawing,
          spatial: true,
        ).buildEntities(_selection, around: list.bounds),
      );
      for (final i in scene.items) {
        if (i.isEmpty) continue;
        final b = CadBox(i.low + scene.origin, i.high + scene.origin);
        box = box == null ? b : box | b;
      }
    }
    _selectionBox = (_selectionVersion, list, box);
    return box;
  }

  /// Selected entities, in selection order.
  List<CadEntity> get selection => List.unmodifiable(_selection);

  /// Selects [es], or adds them to the selection. Objects that are hidden
  /// or on a locked layer are left out (see [isSelectable]).
  void select(Iterable<CadEntity> es, {bool add = false}) {
    final next = add ? [..._selection] : <CadEntity>[];
    final seen = Set<CadEntity>.identity()..addAll(next);
    final pick = _pick;
    for (final e in es) {
      if (!_isPickable(e)) continue;
      // What draws nothing can't be hidden (a layout's own viewport).
      final shown = pick.showsIfPresent(e, isLayerVisible);
      if ((shown ?? true) && seen.add(e)) next.add(e);
    }
    _selection = next;
    _selectionVersion++;
    notifyListeners();
  }

  /// What SELECTSIMILAR compares, besides the type.
  Set<CadSimilar> similarBy = {CadSimilar.layer, CadSimilar.name};

  /// Selects everything of the same type as any of [patterns] that also has
  /// the same [similarBy] properties.
  void selectSimilar(Iterable<CadEntity> patterns) {
    Object key(CadEntity e) {
      final p = e.props;
      bool by(CadSimilar s) => similarBy.contains(s);
      return (
        entityTypeLabel(e, strings),
        by(CadSimilar.layer) ? p.layer.toUpperCase() : null,
        by(CadSimilar.color) ? p.color : null,
        by(CadSimilar.linetype) ? p.linetype.toString().toUpperCase() : null,
        by(CadSimilar.lineweight) ? p.lineweight : null,
        !by(CadSimilar.name)
            ? null
            : switch (e) {
                // Every dimension has a block of its own.
                CadInsert(:final block) when !block.startsWith('*') =>
                  block.toUpperCase(),
                CadImage(:final fileName) => fileName.toUpperCase(),
                _ => null,
              },
      );
    }

    final keys = patterns.map(key).toSet();
    select(entities.where((e) => isSelectable(e) && keys.contains(key(e))));
  }

  /// Selects what a menu is opened on, [hit], unless it is part of the
  /// selection already. On nothing, the selection stays.
  void selectForMenu(CadEntity? hit) {
    if (hit == null || !isSelectable(hit)) return;
    if (!_selection.any((e) => identical(e, hit))) select([hit]);
  }

  void deselect(Iterable<CadEntity> es) {
    final drop = Set<CadEntity>.identity()..addAll(es);
    _selection = [
      for (final e in _selection)
        if (!drop.contains(e)) e,
    ];
    _selectionVersion++;
    notifyListeners();
  }

  void clearSelection() {
    if (_selection.isEmpty) return;
    _selection = [];
    _selectionVersion++;
    notifyListeners();
  }

  /// Selects everything selectable in the current space.
  void selectAll() {
    final pick = _pick;
    final next = <CadEntity>[];
    for (final e in entities) {
      if (_isPickable(e) && pick.shows(e, isLayerVisible)) next.add(e);
    }
    _selection = next;
    _selectionVersion++;
    notifyListeners();
  }

  // How the next click selects. Points are in drawing coordinates, so that
  // the view can move between clicks.
  _Pick _picking = _Pick.auto;
  bool _removing = false;
  final _pickPath = <Offset>[];

  /// [_pickPath] in space, for when the drawing is turned.
  final _pickSpace = <CadVec3>[];

  void _endPicking() {
    _picking = _Pick.auto;
    _pickPath.clear();
    _pickSpace.clear();
  }

  /// Whether the next click is a point of a selection window, fence or
  /// polygon rather than on an object.
  bool get placingSelection => _pickPath.isNotEmpty || _picking.isPath;

  /// Points placed so far of a selection window (one), fence or polygon.
  List<Offset> get selectionPath => List.unmodifiable(_pickPath);

  /// Whether [selectionPath] is one corner of a window.
  bool get placingWindow => _pickPath.isNotEmpty && !_picking.isPath;

  /// Whether [selectionPath] is a polygon rather than a fence.
  bool get placingPolygon => _picking.isPath && _picking != _Pick.fence;

  /// Whether selecting between corners [a] and [b] takes what it touches,
  /// or only what is wholly inside.
  bool selectsCrossing(Offset a, Offset b) => _crossingFrom(_turned(a), b);

  bool _crossingFrom(Offset a, Offset b, {bool turned = true}) =>
      switch (_picking) {
        _Pick.window || _Pick.windowPolygon => false,
        _Pick.crossing || _Pick.crossingPolygon || _Pick.fence => true,
        _Pick.auto || _Pick.box => (turned ? _turned(b) : b).dx < a.dx,
      };

  /// The upright window on the screen between [from] and [to], or what is
  /// being placed with its next point at [to]: its corners there, and what
  /// it selects.
  ({List<Offset> corners, List<CadEntity> hits, bool crossing, bool closed})
  selectionTo(Offset to, {Offset? from}) {
    final path = [
      if (from != null)
        from
      else if (_lens case final lens?)
        for (final p in _pickSpace) lens.project(p)
      else
        for (final p in _pickPath) toScreen(p),
    ];
    final box = from != null || placingWindow;
    final a = path.lastOrNull ?? to;
    final corners = box
        ? [a, Offset(to.dx, a.dy), to, Offset(a.dx, to.dy)]
        : [...path, to];
    final crossing = _crossingFrom(a, to, turned: false);
    final List<CadEntity> hits;
    if (_lens case final lens?) {
      hits = [
        for (final e in lens.within(
          corners,
          crossing: crossing,
          open: !box && !placingPolygon,
        ))
          if (_isPickable(e)) e,
      ];
    } else if (from != null) {
      hits = inWindow(toWorld(from), toWorld(to));
    } else {
      hits = selectionPreview(toWorld(to));
    }
    return (
      corners: corners,
      hits: hits,
      crossing: crossing,
      closed: box || placingPolygon,
    );
  }

  /// What the window, fence or polygon being placed selects with [next] as
  /// its next point.
  List<CadEntity> selectionPreview(Offset next) {
    if (_pickPath.isEmpty) return const [];
    return _picking.isPath
        ? _onPath([..._pickPath, next])
        : inWindow(_pickPath.single, next);
  }

  /// What the upright window on the screen between [a] and [b] selects.
  List<CadEntity> inWindow(Offset a, Offset b) {
    final crossing = selectsCrossing(a, b);
    if (rotation == 0) return entitiesInBox(a, b, crossing: crossing);
    final p = _turned(a), q = _turned(b);
    return _pick.selectPolygon(
      [
        for (final c in [p, Offset(q.dx, p.dy), q, Offset(p.dx, q.dy)])
          () {
            final w = _turned(c, -1);
            return (w.dx, w.dy);
          }(),
      ],
      crossing: crossing,
      include: isLayerVisible,
      where: _isPickable,
    );
  }

  /// [p] turned as the drawing is on the screen ([by] -1: back again).
  Offset _turned(Offset p, [int by = 1]) {
    final a = rotation * by;
    if (a == 0) return p;
    final c = math.cos(a), s = math.sin(a);
    return Offset(p.dx * c - p.dy * s, p.dx * s + p.dy * c);
  }

  List<CadEntity> _onPath(List<Offset> path) {
    final pts = [for (final p in path) (p.dx, p.dy)];
    return _picking == _Pick.fence
        ? _pick.selectFence(pts, include: isLayerVisible, where: _isPickable)
        : _pick.selectPolygon(
            pts,
            crossing: _picking == _Pick.crossingPolygon,
            include: isLayerVisible,
            where: _isPickable,
          );
  }

  void _pickUp(List<CadEntity> es, bool remove) {
    _endPicking();
    remove || _removing ? deselect(es) : select(es, add: true);
  }

  /// A click at [screen] while selecting: adds the entity under it (or
  /// removes it with [remove], AutoCAD's Shift+click). An empty spot is the
  /// first corner of a window, which the next click completes, unless
  /// [window] is false: then it clears the selection when not in a command.
  void selectAt(Offset screen, {bool remove = false, bool window = true}) {
    if (_lens case final lens?
        when window || _command != null || placingSelection) {
      _selectInSpace(lens, screen, remove);
      return;
    }
    if (!window && _command == null && !placingSelection) {
      final e = entityOnScreen(screen);
      if (e != null) {
        _pickUp([e], remove);
      } else if (!remove) {
        clearSelection();
      }
      return;
    }
    _selectAtWorld(toWorld(screen), remove);
  }

  void _selectInSpace(CadLens lens, Offset screen, bool remove) {
    if (placingWindow) {
      _pickUp(selectionTo(screen).hits, remove);
      return;
    }
    if (_picking == _Pick.auto) {
      final e = entityAt(_look3d(lens, screen));
      if (e != null) {
        _pickUp([e], remove);
        return;
      }
    }
    final p = lens.facing(screen);
    _pickPath.add(_flat(p));
    _pickSpace.add(p);
    notifyListeners();
  }

  void _selectAtWorld(Offset p, bool remove) {
    if (placingWindow) {
      _pickUp(inWindow(_pickPath.single, p), remove);
      return;
    }
    if (_picking == _Pick.auto) {
      final e = entityAt(p);
      if (e != null) {
        _pickUp([e], remove);
        return;
      }
    }
    _pickPath.add(p);
    _pickSpace.add(CadVec3(p.dx, p.dy));
    notifyListeners();
  }

  /// Window (dragged left to right: wholly inside) or crossing (right to
  /// left: touching) selection between two screen points. [remove], for
  /// Shift, takes the objects out of the selection. While turned in space
  /// that is only when all of them are in it: otherwise it adds the rest.
  void selectBox(Offset from, Offset to, {bool remove = false}) {
    final hits = selectionTo(to, from: from).hits;
    if (remove && (_lens != null || selection.isEmpty)) {
      final chosen = Set<CadEntity>.identity()..addAll(selection);
      remove = hits.every(chosen.contains);
    }
    _pickUp(hits, remove);
  }

  /// Takes back what the first click of a double-click on nothing, or on a
  /// grip, began. False when a command is running.
  bool undoFirstClick() {
    final cmd = _command;
    if (cmd is GripCommand && cmd.untouched) _command = null;
    if (_command != null) return false;
    _endPicking();
    return true;
  }

  /// Ways to select that a command collecting objects offers. More can be
  /// typed: see [_selectOption].
  List<String> get selectionOptions => _picking.isPath
      ? [if (_pickPath.isNotEmpty) 'Undo']
      : placingSelection
      ? const []
      : ['ALL', 'Last', if (_previousNow.isNotEmpty) 'Previous', 'Fence'];

  /// The prompt while selecting takes something other than objects to add.
  String? get selectionPrompt => _picking.isPath
      ? (_pickPath.isEmpty ? strings.promptFirstPoint : strings.promptNextPoint)
      : placingWindow
      ? strings.promptOtherCorner
      : _picking != _Pick.auto
      ? strings.promptFirstCorner
      : _removing
      ? strings.promptRemoveObjects
      : null;

  static const _selectWords = [
    'Window',
    'Last',
    'Crossing',
    'BOX',
    'ALL',
    'Fence',
    'WPolygon',
    'CPolygon',
    'Add',
    'Remove',
    'Previous',
    'AUto',
  ];

  /// A typed way to select, as nanoCAD and AutoCAD name them.
  bool _selectOption(String typed) {
    if (_picking.isPath) {
      if (_pickPath.isEmpty || !_isOption('Undo', typed)) return false;
      _pickPath.removeLast();
      _pickSpace.removeLast();
      return true;
    }
    final word = _selectWords.where((w) => _isOption(w, typed)).firstOrNull;
    if (word == null || placingWindow) return false;
    switch (word) {
      case 'ALL':
        _pickUp(entities.where(isSelectable).toList(), false);
      case 'Last':
        final last = entities.reversed.where(isSelectable).firstOrNull;
        _pickUp([?last], false);
      case 'Previous':
        _pickUp(_previousNow, false);
      case 'Add':
        _removing = false;
      case 'Remove':
        _removing = true;
      default:
        _picking = switch (word) {
          'Window' => _Pick.window,
          'Crossing' => _Pick.crossing,
          'BOX' => _Pick.box,
          'Fence' => _Pick.fence,
          'WPolygon' => _Pick.windowPolygon,
          'CPolygon' => _Pick.crossingPolygon,
          _ => _Pick.auto,
        };
    }
    return true;
  }

  /// Enter while placing points: a fence or polygon is done, half a window
  /// is dropped.
  void _enterPicking() {
    if (_picking.isPath && _pickPath.length > 1) {
      if (_lens case final lens?) {
        final shape = [for (final p in _pickSpace) lens.project(p)];
        _pickUp([
          for (final e in lens.within(
            shape,
            crossing: _picking != _Pick.windowPolygon,
            open: _picking == _Pick.fence,
          ))
            if (_isPickable(e)) e,
        ], false);
        return;
      }
      _pickUp(_onPath(_pickPath), false);
    } else {
      _endPicking();
    }
  }

  /// Options answer to their [key], to their English name or the start of it
  /// from its key on (as in AutoCAD's international editions), and to their
  /// translated label.
  bool _isOption(String keyword, String typed, [String? key]) {
    final k = typed.toUpperCase();
    key ??= keywordKey(keyword);
    return k == key ||
        k.length >= key.length && keyword.toUpperCase().startsWith(k) ||
        keywordLabel(keyword, strings).toUpperCase() == k;
  }

  /// What the last command worked on, for Previous: each object as it was
  /// and as edits have made it since, so that it is found after Undo too.
  List<List<CadEntity>> _previous = [];
  final Map<CadEntity, List<CadEntity>> _previousIndex = Map.identity();

  /// Keeps the selection for the Previous option.
  void rememberSelection() {
    _previousIndex.clear();
    _previous = [
      for (final e in _selection) _previousIndex[e] = [e],
    ];
  }

  void _followPrevious(CadEntity old, CadEntity next) {
    final forms = _previousIndex[old];
    if (forms == null) return;
    forms.add(next);
    _previousIndex[next] = forms;
  }

  List<CadEntity> get _previousNow => [
    for (final forms in _previous) ?forms.where(isSelectable).lastOrNull,
  ];

  /// Layer new entities go on.
  String get currentLayer {
    final l = _currentLayer;
    if (l != null && drawing.layer(l) != null) return l;
    return drawing.layer('0')?.name ?? '0';
  }

  String? _currentLayer;
  set currentLayer(String name) {
    _currentLayer = name;
    notifyListeners();
  }

  /// Properties for new entities.
  CadEntityProps get newProps => CadEntityProps(layer: currentLayer);

  /// Height for new text: the last used, else 2.5 mm on a sheet and a round
  /// number suited to the view elsewhere. Sheets have one of their own, as
  /// the model is seldom at the scale of the paper.
  double get textHeight => _onSheet
      ? _sheetTextHeight ??=
            2.5 * (layout!.unitsPerMm ?? sheetUnitsPerMm(drawing))
      : _textHeight ??= _niceLength(
          _viewport.height / math.max(scale, 1e-12) / 40,
        );
  set textHeight(double v) => _onSheet ? _sheetTextHeight = v : _textHeight = v;
  double? _textHeight, _sheetTextHeight;

  String? _textStyle;

  /// The style new text gets: the one chosen, else Standard, which a drawing
  /// need not define.
  CadTextStyle get textStyle =>
      textStyleNamed(drawing, _textStyle ?? '') ??
      textStyleNamed(drawing, 'Standard') ??
      const CadTextStyle('Standard');

  /// Makes the style called [name] the one new text gets.
  void useTextStyle(String name) {
    _textStyle = name;
    notifyListeners();
  }

  /// Defines or changes text styles, with every text in them.
  void setTextStyles(Iterable<CadTextStyle> styles, {String? label}) =>
      session.setTextStyles(styles, label: label ?? strings.undoEdit);

  /// Puts [texts] in [font], or with none the text drawn from now on. As a
  /// text only names a style, this looks for one in that font that is the
  /// same otherwise, and adds it where there is none.
  void setTextFont(
    CadFontChoice font, {
    List<CadEntity> texts = const [],
    String? label,
  }) {
    final styles = <String, CadTextStyle>{};
    final added = <CadTextStyle>[];
    CadTextStyle inFont(CadTextStyle like) {
      final style = textStyleInFont(drawing, font, like: like);
      return added.where((s) => s.name == style.name).firstOrNull ?? style;
    }

    final undefined = const CadTextStyle('Standard');
    if (texts.isEmpty) {
      final style = inFont(textStyle);
      if (textStyleNamed(drawing, style.name) == null) {
        setTextStyles([style], label: label);
      }
      return useTextStyle(style.name);
    }
    final changes = <CadEntity, CadEntity>{};
    for (final e in texts) {
      final name = switch (e) {
        CadText(:final style) || CadMText(:final style) => style,
        _ => null,
      };
      if (name == null) continue;
      final style = styles[name.toUpperCase()] ??= () {
        final old = textStyleNamed(drawing, name) ?? undefined;
        var style = inFont(old);
        // Two styles that differ can't both become the first new one.
        if (textStyleNamed(drawing, style.name) == null) {
          final taken = added.where((s) => s.name == style.name);
          if (taken.any(
            (s) =>
                s.height != old.height ||
                s.widthFactor != old.widthFactor ||
                s.oblique != old.oblique,
          )) {
            style = font
                .applyTo(old)
                .copyWith(name: '${style.name} (${old.name})', fromXref: false);
          }
          if (!added.any((s) => s.name == style.name)) added.add(style);
        }
        return style;
      }();
      // A text can be wider or more slanted than its style.
      changes[e] = switch (e) {
        CadText() => copyText(e, style: style.name),
        CadMText() => withTextStyle(e, style, plain: true),
        _ => e,
      };
    }
    replaceEntities(
      changes,
      label: label,
      define: CadDefinitions(textStyles: added),
    );
  }

  /// The style new dimensions get: the one chosen, or that of the last
  /// dimension in the space. Null when there is neither, and they are sized
  /// to suit [textHeight].
  CadDimStyle? get dimStyle {
    if (drawing.dimStyle(_dimStyle ?? '') case final chosen?) return chosen;
    final last = entities.reversed.whereType<CadDimension>().firstOrNull;
    if (last == null) return null;
    final style = drawing.dimStyle(last.style.name);
    if (style == null) return null;
    // One drawn before styles were kept, over a Standard nobody set up.
    final own = last.style.differencesFrom(style);
    return style.name.toUpperCase() == 'STANDARD' && own.isNotEmpty
        ? null
        : style;
  }

  /// [dimStyle], with the sizes that the last dimension has of its own when
  /// it is that one's: programs keep a drawing's scale there, and without it
  /// the next dimension can be too small to see.
  ///
  /// On a sheet a style with sizes for the model is scaled to [textHeight].
  CadDimStyle? get newDimensionStyle {
    final style = dimStyle;
    if (style == null) return null;
    if (drawing.dimStyle(_dimStyle ?? '') == null) {
      final from = entities.reversed.whereType<CadDimension>().first;
      final last = from.style;
      // What the last one measured through a viewport or on a view of 3D
      // parts is its own affair.
      return last.withValues({
        if ((_onSheet || viewUnder(from) != null) &&
            last.values.containsKey(CadDimVar.lengthFactor))
          CadDimVar.lengthFactor: style.number(CadDimVar.lengthFactor),
      });
    }
    final size = style.number(CadDimVar.textHeight);
    return _onSheet && size > 0 && style.textHeight > 4 * textHeight
        ? style.withValues({CadDimVar.scale: textHeight / size})
        : style;
  }

  /// [style] for a dimension from [a] to [b], which on a sheet gives the
  /// size of the model when both are seen in a viewport and aren't on
  /// objects of the sheet.
  CadDimStyle dimensionStyleFor(CadDimStyle style, CadVec3 a, CadVec3 b) {
    final v = _viewportMeasured(a, b);
    return v == null
        ? style
        : style.withValues({
            CadDimVar.lengthFactor:
                style.number(CadDimVar.lengthFactor) / v.scale,
          });
  }

  /// The viewport whose model a dimension from [a] to [b] measures.
  CadViewport? _viewportMeasured(CadVec3 a, CadVec3 b) {
    final v = _viewportBehind([a, b]);
    if (v == null) return null;
    final onSheet = attachDimension(
      CadDimension(newProps, kind: CadDimensionKind.aligned, points: [a, b, b]),
      objectsAt([a, b]),
    );
    return onSheet.links.nonNulls.length > 1 ? null : v;
  }

  /// The 2D view of 3D parts that [d] measures something on, if it does.
  ViewInPlace? viewUnder(CadDimension d) => viewMeasured(
    drawing,
    entities,
    d.links.isEmpty ? attachDimension(d, objectsAt(d.points)) : d,
  );

  /// What to measure at [p]: the object there, or of a 2D view of 3D parts
  /// the line, circle or arc, as it is drawn there.
  CadEntity? measuredAt(Offset p) {
    final e = visibleEntityAt(p);
    if (e != null &&
        e is! CadViewport &&
        ViewInPlace.of(e, e is CadInsert ? drawing.block(e.block) : null) ==
            null) {
      return e;
    }
    final at = CadVec3(p.dx, p.dy);
    return viewUnderPoints(drawing, entities, [
          at,
        ])?.lineAt(at, pickRadius / scale) ??
        e;
  }

  /// [d], a new radius or diameter, with that of the part when it is on a view
  /// of 3D parts.
  CadDimension trueRadius(CadDimension d) {
    final view = viewUnder(d);
    return view == null ? d : timesLength(d, 1 / view.scale);
  }

  /// [d], a new angle, marked when it is on a view of 3D parts that doesn't
  /// show their angles.
  ({CadDimension dimension, bool isTrue}) trueAngle(CadDimension d) {
    final isTrue = viewUnder(d)?.hasAngleOf(d) ?? true;
    return (dimension: isTrue ? d : markLost(d), isTrue: isTrue);
  }

  /// [to] with the size of what it measures, when that is on a view of 3D
  /// parts and it was [d] before one of its ends went somewhere else.
  CadDimension _resized(CadDimension d, CadDimension to) {
    final ends = [...linkablePoints(d)];
    if (!isLength(d) ||
        to.kind != d.kind ||
        ends.where((i) => to.points[i] != d.points[i]).length != 1) {
      return to;
    }
    final was = viewUnder(d), now = viewUnder(to);
    if (was == null && now == null) return to;
    // What one unit of it stands for, before and after.
    double? unit(CadDimension d, ViewInPlace? on) {
      if (on == null) {
        return 1 / (_viewportBehind(measuredPoints(d))?.scale ?? 1);
      }
      final length = on.lengthOf(d, _viewedPoints), drawn = d.measurement ?? 0;
      return length == null || drawn < 1e-9 ? null : length / drawn;
    }

    final a = unit(d, was), b = unit(to, now);
    if (b == null) return markLost(to);
    // An own factor of it stays, if there is anything to tell it by.
    if (a != null && a > 0) return timesLength(to, b / a);
    final own = drawing.dimStyle(to.style.name)?.number(CadDimVar.lengthFactor);
    return timesLength(
      to,
      b * (own ?? 1) / to.style.number(CadDimVar.lengthFactor),
    );
  }

  (CadVec3, CadVec3)? _viewedPoints(ModelView view, CadVec3 a, CadVec3 b) {
    final asked = (contentVersion, view, a, b);
    if (_viewedAsked == asked) return _viewedFound;
    _viewedAsked = asked;
    final parts = Set<CadEntity>.identity()
      ..addAll([
        for (final e in view.of(shownModel(drawing)) ?? const <CadEntity>[])
          if (showsPart(drawing, e)) e,
      ]);
    return _viewedFound = modelPointsBehind(
      _modelScene,
      viewportLookingAs(view.look, math.max(a.length, b.length)),
      a,
      b,
      shows: (item) =>
          parts.contains(item.place?.path.first) &&
          item.primitive.isShown(isLayerVisible),
    );
  }

  Object? _viewedAsked;
  (CadVec3, CadVec3)? _viewedFound;

  /// [d], a new length in a style made from [own], with the true size of what
  /// it measures on a sheet where the model is seen from a corner, and on a
  /// view of 3D parts: every direction is shortened differently there, views
  /// have scales, and their middle can be left out. Not so (`isTrue`) when an
  /// end isn't on a line of the model.
  ({CadDimension dimension, bool isTrue}) trueLength(
    CadDimension d,
    CadDimStyle own,
  ) {
    if (viewUnder(d) case final view?) {
      final length = view.lengthOf(d, _viewedPoints), drawn = d.measurement;
      if (length == null || drawn == null || drawn < 1e-9) {
        return (dimension: markLost(d), isTrue: false);
      }
      final k = own.number(CadDimVar.lengthFactor) * length / drawn;
      return (
        dimension: timesLength(d, k / d.style.number(CadDimVar.lengthFactor)),
        isTrue: true,
      );
    }
    final v = _viewportMeasured(d.points[0], d.points[1]);
    if (v == null || !v.isPictorial) return (dimension: d, isTrue: true);
    final ends = _behind(v, d.points[0], d.points[1]);
    return ends == null
        ? (dimension: d, isTrue: false)
        : (
            dimension: showingLength(
              d,
              ends.$1,
              ends.$2,
              factor: own.number(CadDimVar.lengthFactor),
            ),
            isTrue: true,
          );
  }

  /// See [modelPointsBehind]. The last answer is kept, because a preview
  /// asks again with every move of the pointer.
  (CadVec3, CadVec3)? _behind(CadViewport v, CadVec3 a, CadVec3 b) {
    final asked = (contentVersion, v, a, b);
    if (_behindAsked == asked) return _behindFound;
    final frozen = {for (final l in v.frozenLayers) l.toUpperCase()};
    _behindAsked = asked;
    return _behindFound = modelPointsBehind(
      _modelScene,
      v,
      a,
      b,
      shows: (item) => item.primitive.isShown(
        (l) => isLayerVisible(l) && !frozen.contains(l.toUpperCase()),
      ),
    );
  }

  Object? _behindAsked;
  (CadVec3, CadVec3)? _behindFound;

  /// Model space in 3D, for what a sheet shows of it.
  CadScene get _modelScene {
    if (_modelSceneOf != contentVersion) {
      _modelSceneNow = CadScene.of(drawing, hidden: _hidden);
      _modelSceneOf = contentVersion;
    }
    return _modelSceneNow!;
  }

  CadScene? _modelSceneNow;
  int? _modelSceneOf;

  /// What there is to snap to on the 3D parts that this sheet shows; null
  /// for none.
  CadViewportSnaps? get _partSnaps {
    if (!_onSheet) return null;
    final of = (contentVersion, layout);
    if (_partSnapsOf != of) {
      _partSnapsNow = drawing.modelSpace.any((e) => showsPart(drawing, e))
          ? CadViewportSnaps(_modelScene, _showing)
          : null;
      _partSnapsOf = of;
    }
    return _partSnapsNow;
  }

  CadViewportSnaps? _partSnapsNow;
  Object? _partSnapsOf;

  /// The viewport of the sheet that shows all of [points], topmost first.
  CadViewport? _viewportBehind(Iterable<CadVec3> points) {
    if (!_onSheet) return null;
    bool inside(CadViewport v, CadVec3 p) {
      final r = CadDimensionLink.tolerance(p);
      return [
        for (final x in [p.x - r, p.x + r])
          for (final y in [p.y - r, p.y + r]) viewportHolds(v, x, y),
      ].every((held) => held);
    }

    return _showing.where((v) => points.every((p) => inside(v, p))).lastOrNull;
  }

  /// [e], a new dimension of this space, attached to what it measures, on a
  /// sheet also to the objects that a viewport shows there.
  CadDimension attached(CadDimension e) {
    final d = attachDimension(e, objectsAt(e.points));
    final measured = linkablePoints(d);
    if (e.kind == CadDimensionKind.ordinate ||
        d.links.isNotEmpty && measured.every((i) => d.links[i] != null)) {
      return d;
    }
    final v = _viewportBehind([for (final i in measured) d.points[i]]);
    if (v == null) return d;
    final frozen = {for (final l in v.frozenLayers) l.toUpperCase()};
    return attachThroughViewport(d, v, [
      for (final o in drawing.modelSpace)
        if (isLayerVisible(o.props.layer) &&
            !frozen.contains(o.props.layer.toUpperCase()) &&
            !_hidden.contains(o) &&
            // Its edges count (see [followParts]), not where it was put.
            !showsPart(drawing, o))
          o,
    ]);
  }

  String? _dimStyle;

  /// Makes the style called [name] the one new dimensions get.
  void useDimStyle(String name) {
    _dimStyle = name;
    notifyListeners();
  }

  /// Defines or changes dimension styles, with every dimension in them.
  void setDimStyles(Iterable<CadDimStyle> styles, {String? label}) =>
      session.setDimStyles(styles, label: label ?? strings.undoEdit);

  /// Distance the last OFFSET used.
  double? offsetDistance;

  /// Radius FILLET uses (0 for a sharp corner).
  double filletRadius = 0;

  /// The walls that SHELL made last, or null before the first.
  double? shellThickness;

  /// Distances CHAMFER uses along the first and second line (0 and 0 for
  /// a sharp corner).
  (double, double) chamferDistances = (0, 0);

  /// Radius of the last CIRCLE, null before the first.
  double? circleRadius;

  /// How RECTANG makes its corners: rounded, cut off, or sharp when all
  /// are 0. Setting one turns the other off.
  ({double fillet, (double, double) chamfer}) rectangleCorners = (
    fillet: 0,
    chamfer: (0, 0),
  );

  /// Width of the lines RECTANG draws.
  double rectangleLineWidth = 0;

  /// Height of the last EXTRUDE, null before the first.
  double? extrudeHeight;

  /// Whether views placed next to another show the side they are on (the
  /// third angle, as in Australia and America) and not the opposite one.
  bool thirdAngle = true;

  /// Width PLINE starts with: the last one set.
  double polylineWidth = 0;

  /// Inner and outer diameter of the last DONUT.
  (double, double) donutDiameters = (0.5, 1);

  /// Length of the arcs of the last REVCLOUD, null before the first.
  double? cloudArcLength;

  /// SPLINE takes control points, not points the curve passes through.
  bool splineByControls = false;

  /// Number of sides the last POLYGON had.
  int polygonSides = 4;

  /// Pattern HATCH uses.
  CadHatchPattern hatchPattern = CadHatchPattern.solid;

  /// For a command that went on by itself, once something took a while.
  void settle() {
    if (!_disposed) _settle();
  }

  /// Adds a line to the command history (a command's feedback).
  void note(String message) {
    _log(message);
    notifyListeners();
  }

  /// Cutting edges or boundaries for TRIM/EXTEND on [e]: the curves of
  /// other visible objects (near [e] unless [everywhere]).
  List<CadCurve> edgesFor(CadEntity e, {bool everywhere = false}) {
    final b = _pick.boundsOf(e);
    final Iterable<CadEntity> others = everywhere || b == null
        ? shownEntities
        : _pick.near(b.minX, b.minY, b.maxX, b.maxY);
    return [
      for (final o in others)
        if (!identical(o, e) && isLayerVisible(o.props.layer)) ...curvesOf(o),
    ];
  }

  /// Replaces [old] with [pieces] (TRIM): the first takes its place in
  /// draw order; none removes it.
  void replaceWithPieces(
    CadEntity old,
    List<CadEntity> pieces, {
    String? label,
  }) {
    final l = label ?? strings.undoEdit;
    _selection = [
      for (final e in _selection)
        if (!identical(e, old)) e,
    ];
    if (pieces.isEmpty) {
      session.change(entities, remove: [old], label: l);
    } else {
      session.change(
        entities,
        replace: {old: pieces.first},
        add: pieces.skip(1),
        label: l,
      );
    }
  }

  /// Replaces each key of [changes] with its parts (EXPLODE), selecting
  /// the results.
  void explode(Map<CadEntity, List<CadEntity>> changes) {
    for (final parts in changes.values) {
      for (final p in parts) {
        _ensureLayer(p.props.layer);
      }
    }
    changes.forEach((e, parts) => _followPrevious(e, parts.first));
    final exploded = Set<CadEntity>.identity()..addAll(changes.keys);
    final keep = [
      for (final e in _selection)
        if (!exploded.contains(e)) e,
    ];
    session.change(
      entities,
      label: strings.commandExplode,
      replace: {
        for (final MapEntry(:key, :value) in changes.entries) key: value.first,
      },
      add: [for (final parts in changes.values) ...parts.skip(1)],
    );
    select([...keep, for (final parts in changes.values) ...parts]);
  }

  static double _niceLength(double v) {
    if (!(v > 0) || !v.isFinite) return 1;
    final p = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    final m = v / p;
    return (m < 2 ? 1 : (m < 5 ? 2.5 : 5)) * p;
  }

  void _ensureLayer(String name) {
    if (drawing.layer(name) == null) {
      drawing.layers[name] = CadLayer(name);
      drawing.invalidateIndexes();
    }
  }

  /// [es] as they go into the current space: the first viewport of a layout
  /// is taken for the sheet itself, so one is put in before any other.
  List<CadEntity> _withSheet(List<CadEntity> es) {
    if (!_onSheet ||
        !es.any((e) => e is CadViewport) ||
        entities.any((e) => e is CadViewport)) {
      return es;
    }
    final sheet = CadBounds();
    if (paper case final paper?) {
      sheet.addBounds(paper.sheet);
    } else {
      sheet.addBounds(_displayList.bounds);
      for (final v in es.whereType<CadViewport>()) {
        sheet.addBounds(viewportBounds(v));
      }
    }
    return [sheetViewport(sheet), ...es];
  }

  /// The visible objects of the current space that reach any of [points], in
  /// draw order.
  List<CadEntity> objectsAt(Iterable<CadVec3> points) {
    final found = Set<CadEntity>.identity();
    for (final p in points) {
      final r = CadDimensionLink.tolerance(p);
      found.addAll(_pick.near(p.x - r, p.y - r, p.x + r, p.y + r));
    }
    return [
      for (final e in entities)
        if (found.contains(e) && isLayerVisible(e.props.layer)) e,
    ];
  }

  /// Adds [es] to the current space (selecting them when [select]), in
  /// place of [remove]. They are drawn last, or behind the first of [behind].
  void addEntities(
    List<CadEntity> es, {
    String? label,
    bool select = false,
    CadDefinitions define = const CadDefinitions(),
    List<CadEntity> remove = const [],
    Iterable<CadEntity> behind = const [],
  }) {
    if (es.isEmpty) return;
    if (_height != 0 && (_command?.atHeight ?? false)) {
      es = transformEntities(es, CadMatrix.translation(0, 0, _height));
    }
    for (final e in es) {
      _ensureLayer(e.props.layer);
    }
    session.change(
      entities,
      add: _withSheet(es),
      remove: remove,
      define: define,
      behind: behind,
      label: label ?? strings.undoAdd,
    );
    if (select) this.select(es);
  }

  /// Adds what [clip] holds to the current space, moved by [m], and selects
  /// it. Blocks, layers and styles this drawing lacks come along.
  void paste(CadClipboard clip, CadMatrix m, {String? label}) {
    if (clip.entities.isEmpty) return;
    final (es, define) = clip.pasteInto(drawing, designs: partDesigns);
    if (wouldNest([...es, for (final b in define.blocks) ...b.entities])) {
      note(strings.noteBlockInItself(editedBlock!.name));
      return;
    }
    final out = transformEntities(es, m);
    session.change(
      entities,
      add: _withSheet(out),
      define: define,
      label: label ?? strings.undoAdd,
    );
    for (final e in out) {
      _ensureLayer(e.props.layer);
    }
    select(out);
  }

  /// The block INSERT placed or BLOCK made last.
  String? lastInserted;

  /// Makes the selection a block called [name] with its base at [base],
  /// taking the place of a block of that name, and puts a reference of it
  /// where the selection was.
  void makeBlock(String name, CadVec3 base) {
    final chosen = Set<CadEntity>.identity()..addAll(_selection);
    final own = [
      for (final e in entities)
        if (chosen.contains(e) && e is! CadViewport) e,
    ];
    if (own.isEmpty) return;
    final block = CadBlock(name, basePoint: base, entities: own);
    final ref = insertOf(block, newProps, position: base);
    _ensureLayer(newProps.layer);
    _selection = [];
    lastInserted = name;
    session.change(
      entities,
      label: strings.commandBlock,
      replace: {own.last: ref},
      remove: own.take(own.length - 1),
      blocks: [block],
    );
    select([ref]);
  }

  /// Applies [m] to the selection (or to copies when [copy]), which then
  /// selects the results.
  ///
  /// Mirrored, a part becomes its opposite hand and stays a part, and one
  /// made of solids stays one in another size. Sheet metal keeps its size.
  void transformSelection(CadMatrix m, {bool copy = false, String? label}) {
    if (_selection.isEmpty) return;
    final twins = _twins(m, copy);
    final from = twins.from;
    if (from.isEmpty) return;
    final fits = copy ? null : _fitsWith(from, m);
    if (fits != null && !fits.solved) return note(strings.noteFitsRefuse);
    final along = _alongWith(fits);
    final chosen = Set<CadEntity>.identity()..addAll(from);
    // Avoid checking every replaced entity against the pick index in _follow()
    // when we are about to replace _selection with [out].
    if (!copy && from.length == _selection.length) _selection = const [];
    final out = session
        .transform(
          entities,
          [
            ...from,
            for (final e in along.keys)
              if (!chosen.contains(e)) e,
          ],
          m,
          copy: copy,
          label: label,
          instead: {...twins.instead, ...along},
          blocks: [...twins.blocks, ?fits?.assembly.block(drawing)],
          elsewhere: twins.elsewhere,
        )
        .sublist(0, from.length);
    if (!copy) {
      for (var i = 0; i < out.length; i++) {
        _followPrevious(from[i], out[i]);
      }
      _selection = out;
      _selectionVersion++;
      _noteFits(fits, chosen);
      notifyListeners();
    }
  }

  /// The parts that are fitted together, as the drawing keeps them now.
  DrawingAssembly get _assembly {
    if (_assemblyRevision != session.revision) {
      _assemblyRevision = session.revision;
      _assemblyNow = DrawingAssembly.of(drawing);
    }
    return _assemblyNow;
  }

  int? _assemblyRevision;
  late DrawingAssembly _assemblyNow;

  /// What the fits of [es] ask for when these are moved by [m]. Null when
  /// they have none.
  FittedMove? _fitsWith(Iterable<CadEntity> es, CadMatrix m) {
    // Mirrored or in another size it isn't the part that was fitted.
    final rigid = m.determinant > 0 && (m.spatialScale - 1).abs() < 1e-9;
    return _fitsOf(es, (e) => rigid ? transformEntity(e, m) : null);
  }

  FittedMove? _fitsOf(
    Iterable<CadEntity> es,
    CadEntity? Function(CadInsert e) after,
  ) {
    if (!identical(entities, drawing.modelSpace)) return null;
    final kept = _assembly;
    if (kept.assembly.mates.isEmpty) return null;
    final to = Map<CadInsert, Frame3?>.identity();
    for (final e in es) {
      if (e is! CadInsert || kept.idOf(e) == null) continue;
      final base = drawing.block(e.block)!.basePoint;
      to[e] = switch (after(e)) {
        final CadInsert n when n.block == e.block => placeOfInsert(n, base),
        _ => null,
      };
    }
    return to.isEmpty ? null : kept.moving(to);
  }

  /// The inserts that [fits] puts somewhere else than was asked for, and
  /// what takes their place.
  Map<CadEntity, CadEntity> _alongWith(FittedMove? fits) =>
      Map<CadEntity, CadEntity>.identity()..addAll({
        for (final e in fits?.along.keys ?? const <CadInsert>[])
          e: transformEntity(e, _motion(e, fits!.along[e]!)),
      });

  CadMatrix _motion(CadInsert e, Frame3 to) {
    final base = drawing.block(e.block)!.basePoint;
    return to.moveFrame(placeOfInsert(e, base)!.inverse).matrix;
  }

  /// Says what the fits did to a move of [chosen].
  void _noteFits(FittedMove? fits, Set<CadEntity> chosen) {
    if (fits == null) return;
    final others = fits.along.keys.where((e) => !chosen.contains(e)).length;
    if (fits.short) {
      note(strings.noteFitsShort);
    } else if (others > 0) {
      note(strings.noteFitsAlong(others));
    }
    if (fits.lost > 0) note(strings.noteFitsLost(fits.lost));
  }

  /// Where the selection is seen while a command is about to move it by [m]:
  /// objects with how far they go, those that are fitted to them included.
  /// Empty when the fits don't allow it.
  List<(List<CadEntity>, CadMatrix)> movesWith(CadMatrix m) {
    final fits = _fitsWith(_selection, m);
    if (fits == null) return [(_selection, m)];
    if (!fits.solved) return const [];
    return [
      (
        [
          for (final e in _selection)
            if (!fits.along.containsKey(e)) e,
        ],
        m,
      ),
      for (final MapEntry(:key, :value) in fits.along.entries)
        ([key], _motion(key, value)),
    ];
  }

  /// What of the selection [m] applies to, and the parts in it that need a
  /// design of their own for that.
  ({
    List<CadEntity> from,
    Map<CadEntity, CadEntity> instead,
    List<CadBlock> blocks,
    Map<List<CadEntity>, Map<CadEntity, CadEntity>> elsewhere,
  })
  _twins(CadMatrix m, bool copy) {
    final mirrors = m.determinant < 0;
    final scale = m.spatialScale;
    final scales = (scale - 1).abs() > 1e-9;
    final instead = Map<CadEntity, CadEntity>.identity();
    final blocks = <CadBlock>[];
    var elsewhere = const <List<CadEntity>, Map<CadEntity, CadEntity>>{};
    final d = drawing;
    final keeps = d.format != CadFormat.dgnV7 && d.format != CadFormat.dgnV8;
    if (!keeps || mirrors == scales) {
      return (
        from: _selection,
        instead: instead,
        blocks: blocks,
        elsewhere: elsewhere,
      );
    }
    final made = <String, (PartTwin, CadBlock)?>{};
    var number = 0;
    String newName() {
      while (true) {
        final name = 'PART${++number}';
        if (d.block(name) == null) return name;
      }
    }

    (PartTwin, CadBlock)? make(CadBlock b) {
      try {
        var part = PartSource.decode(b.source);
        if (mirrors && isForeignSolid(b)) {
          // One with its corners changed wouldn't be the same part.
          final (found, :squared) = recognizeBlock(b, d.units);
          if (!squared) part = found;
        }
        if (part == null) return null;
        final alone = !mirrors && !copy && timesShown(d, b.name) == 1;
        final twin = mirrors
            ? PartTwin.mirrored(part)
            : PartTwin.scaled(part, scale, same: alone);
        if (twin == null) return null;
        if (alone) {
          final change = changePart(
            d,
            twin.source,
            builders: workshopBuilders(d),
          );
          blocks.addAll(change.blocks);
          elsewhere = {...elsewhere, ...change.replace};
          final now = change.blocks.firstWhere((n) => n.name == b.name);
          return (twin, now);
        }
        final block = twin.source.block(
          newName(),
          props: b.entities.firstOrNull?.props ?? const CadEntityProps(),
        )!;
        blocks.add(block);
        return (twin, block);
      } on SolidException {
        return null;
      } on SheetMetalException {
        return null;
      } on FormatException {
        return null;
      }
    }

    var sheets = false;
    final from = <CadEntity>[];
    for (final e in _selection) {
      final b = e is CadInsert ? d.block(e.block) : null;
      if (e is! CadInsert || b == null) {
        from.add(e);
        continue;
      }
      if (scales &&
          PartSource.decode(b.source)?.kind == PartSource.sheetMetalKind) {
        sheets = true;
        continue;
      }
      from.add(e);
      final place = e.columns > 1 || e.rows > 1 || e.clip.isNotEmpty
          ? null
          : placeOfInsert(e, b.basePoint);
      if (place == null) continue;
      final twin = made.putIfAbsent(b.name, () => make(b));
      if (twin == null) continue;
      final (design, block) = twin;
      final at = insertAt(
        e.props,
        block.name,
        design.at(place, m.map),
        block.basePoint,
      );
      instead[e] = CadInsert(
        at.props,
        block: at.block,
        position: at.position,
        rotation: at.rotation,
        normal: at.normal,
        attributes: (transformEntity(e, m) as CadInsert).attributes,
      );
    }
    if (sheets) note(strings.noteSheetMetalSize);
    return (from: from, instead: instead, blocks: blocks, elsewhere: elsewhere);
  }

  void eraseSelection({String? label}) {
    if (_selection.isEmpty) return;
    final gone = _selection;
    _selection = [];
    session.change(
      entities,
      remove: gone,
      label: label ?? strings.commandErase,
    );
  }

  /// Where COPYCLIP and the like put objects, and PASTECLIP takes them from.
  /// Give the controllers of several drawings the same one to copy between
  /// them.
  ValueNotifier<CadClipboard?> clipboard = ValueNotifier(null);

  /// Removes the selection and returns it for [paste], cancelling any
  /// command in progress. Null when nothing is selected.
  CadClipboard? cut({String? label}) {
    if (!editable || _selection.isEmpty) return null;
    _cancelCommand();
    final clip = CadClipboard(drawing, _selection);
    eraseSelection(label: label);
    return clip;
  }

  /// Replaces [old] with [next] (grip edits, property panels), keeping it
  /// selected if it was.
  void replaceEntity(CadEntity old, CadEntity next, {String? label}) {
    replaceEntities({old: next}, label: label);
  }

  void replaceEntities(
    Map<CadEntity, CadEntity> changes, {
    String? label,
    CadDefinitions define = const CadDefinitions(),
  }) {
    if (changes.isEmpty) return;
    final swap = Map<CadEntity, CadEntity>.identity()
      ..addAll(changes)
      ..updateAll(
        (e, to) =>
            e is CadDimension && to is CadDimension ? _resized(e, to) : to,
      );
    final chosen = {...swap.keys};
    // Not those that only look different.
    final fits = _fitsOf(chosen.where((e) => !_staysPut(e, swap[e]!)), (e) {
      return swap[e];
    });
    if (fits != null && !fits.solved) return note(strings.noteFitsRefuse);
    swap.addAll(_alongWith(fits));
    for (final e in swap.values) {
      _ensureLayer(e.props.layer);
    }
    _selection = [for (final e in _selection) swap[e] ?? e];
    swap.forEach(_followPrevious);
    session.change(
      entities,
      replace: swap,
      blocks: [?fits?.assembly.block(drawing)],
      define: define,
      label: label ?? strings.undoEdit,
    );
    _noteFits(fits, chosen);
  }

  static bool _staysPut(CadEntity e, CadEntity next) =>
      e is CadInsert &&
      next is CadInsert &&
      e.block == next.block &&
      e.position == next.position &&
      e.rotation == next.rotation &&
      e.normal == next.normal &&
      e.scale == next.scale;

  /// Changes the common properties of the selection.
  void setSelectionProps(
    CadEntityProps Function(CadEntityProps) update, {
    String? label,
  }) {
    replaceEntities({
      for (final e in _selection) e: withProps(e, update(e.props)),
    }, label: label ?? strings.undoProperties);
  }

  bool undo() {
    _cancelCommand();
    if (_hidLast) {
      _setHidden(_hideSteps.removeLast().before, undoing: true);
      return true;
    }
    return session.undo();
  }

  bool redo() {
    _cancelCommand();
    return session.redo();
  }

  // --- grips ---

  /// Most selected entities that still show grips (AutoCAD GRIPOBJLIMIT).
  static const gripLimit = 100;

  /// Grips of the selection, when it is small enough and no command runs
  /// but one that moves a grip.
  List<(CadEntity, CadGrip)> get grips {
    if (!editable ||
        _command != null && _command is! GripCommand ||
        _selection.length > gripLimit) {
      return const [];
    }
    return [
      for (final e in _selection)
        for (final g in gripsOf(e)) (e, g),
    ];
  }

  /// Grip size in screen pixels (half the square's side).
  double gripRadius = 5;

  (CadEntity, CadGrip)? gripAt(Offset screen) {
    for (final eg in grips.reversed) {
      final p = gripOnScreen(eg);
      if ((p.dx - screen.dx).abs() <= gripRadius + 2 &&
          (p.dy - screen.dy).abs() <= gripRadius + 2) {
        return eg;
      }
    }
    return null;
  }

  // --- handles ---

  /// The handles shown: those of the running command, or on the selection
  /// while the drawing is turned in space.
  CadHandles? get handles {
    final lens = _lens;
    if (lens == null || lens.taken || !editable || _tool != CadTool.select) {
      return null;
    }
    final arm = gripRadius > 6 ? 104.0 : 84.0;
    final cmd = _command;
    if (cmd != null) {
      return switch (cmd.handles) {
        (final at, final kinds) => CadHandles(lens, at, kinds: kinds, arm: arm),
        null => null,
      };
    }
    if (placingSelection) return null;
    final box = selectionBounds;
    return box == null ? null : CadHandles(lens, box.center, arm: arm);
  }

  CadHandle? _handleAt(Offset screen) => handles?.hit(screen, gripRadius + 1);

  /// Takes hold of the handle at [screen], for the pointer to move until the
  /// next click or a number is typed; false when there is none.
  bool beginHandle(Offset screen) {
    final all = handles;
    final h = all?.hit(screen, gripRadius + 1);
    if (all == null || h == null) return false;
    final cmd = _command;
    if (cmd != null) {
      cmd.takeHandle(h);
      _settle();
      return true;
    }
    final hold = all.hold(h);
    final from = hold.under(_lens, screen, Offset.zero);
    if (from == null) return false;
    // Not startCommand: Enter doesn't repeat it.
    final next = commandForHandle(this, h, hold, from);
    _command = next;
    next.started();
    _height = from.z;
    pointer.value = _pointerAt(screen);
    notifyListeners();
    return true;
  }

  double _gripHeight((CadEntity, CadGrip) eg) =>
      _lens?.heightOf(eg.$1, eg.$2.x, eg.$2.y) ?? 0;

  /// Where the grip [eg] is on the screen.
  Offset gripOnScreen((CadEntity, CadGrip) eg) =>
      toScreen(Offset(eg.$2.x, eg.$2.y), height: _gripHeight(eg));

  (CadEntity, CadGrip)? _gripDrag;

  /// The grip being dragged.
  (CadEntity, CadGrip)? get gripDrag => _gripDrag;

  /// The grip being moved, by dragging or by clicking where it goes.
  (CadEntity, CadGrip)? get hotGrip => switch (_command) {
    final GripCommand cmd => (cmd.entity, cmd.grip),
    _ => _gripDrag,
  };

  /// Starts dragging the grip at [screen]; false when there is none.
  bool beginGripDrag(Offset screen) {
    final g = gripAt(screen);
    if (g == null || _inside != null && !isInActiveViewport(screen)) {
      return false;
    }
    _gripDrag = g;
    _height = _gripHeight(g);
    notifyListeners();
    return true;
  }

  /// The entity as it would be with the dragged grip at [world].
  CadEntity? gripPreview(Offset world) {
    final d = _gripDrag;
    if (d == null) return null;
    final was = d.$1, next = moveGrip(was, d.$2, world.dx, world.dy);
    return was is CadDimension && next is CadDimension
        ? _resized(was, next)
        : next;
  }

  /// [e] with its grip [g] at [p]. Putting an end of a dimension that was
  /// marked where it belongs says what its size is of again.
  CadEntity withGripAt(CadEntity e, CadGrip g, Offset p) {
    final next = moveGrip(e, g, p.dx, p.dy);
    return e is CadDimension &&
            next is CadDimension &&
            linkablePoints(e).any((i) => e.points[i] != next.points[i])
        ? unmarkLost(next, drawing.dimStyles[next.style.name])
        : next;
  }

  /// Drops the dragged grip at [screen] (snapped).
  void endGripDrag(Offset screen) {
    final d = _gripDrag;
    if (d == null) return;
    final p = _lens == null ? null : gripPoint(screen);
    _gripDrag = null;
    _height = 0;
    _finishGrip(d, p ?? gripPoint(screen));
  }

  void _finishGrip((CadEntity, CadGrip) d, Offset p) {
    if (p.dx == d.$2.x && p.dy == d.$2.y) {
      notifyListeners();
      return;
    }
    replaceEntity(d.$1, withGripAt(d.$1, d.$2, p), label: strings.undoGripEdit);
  }

  /// Where a dragged grip lands: object snaps, then ortho from the
  /// grip's start.
  Offset gripPoint(Offset screen) => _pointerAt(screen).point;

  // --- commands ---

  CadCommand? _command;

  /// The command in progress.
  CadCommand? get command => _command;

  /// Name of the last command, which Enter repeats.
  String? lastCommand;

  /// Short history of what the command line said, newest last.
  final List<String> history = [];

  int _historyVersion = 0;

  /// Increments whenever a line is added to [history].
  int get historyVersion => _historyVersion;

  /// What was typed on the command line, newest last, for the host's Up and
  /// Down keys to bring back.
  final List<String> typed = [];

  /// Keeps [input] in [typed], once when it is given again and again.
  void keepTyped(String input) {
    final t = input.trim();
    if (t.isEmpty || t == typed.lastOrNull) return;
    typed.add(t);
    if (typed.length > 200) typed.removeAt(0);
  }

  void _log(String line) {
    CadDiagnostics.log?.call(line);
    history.add(line);
    if (history.length > 200) history.removeAt(0);
    _historyVersion++;
  }

  /// Whether CAL waits for a sum while [command] waits for its answer.
  bool _calculating = false;

  /// Whether what is typed next is free text, in which a space doesn't end
  /// the input.
  bool get takesText => _calculating || (_command?.acceptsText ?? false);

  /// The options of [commandName] that can be chosen now.
  List<String> get commandOptions => _calculating
      ? const []
      : _zooming
      ? [
          'Extents',
          if (_views.any(_isOfThisView)) 'Previous',
          if (_canZoomToObjects) 'Object',
        ]
      : _command?.options ?? [if (_tool == CadTool.measure && editable) 'Area'];

  /// Whether there is a selection to zoom to, or one can be asked for.
  bool get _canZoomToObjects =>
      _selection.isNotEmpty || editable && _command == null;

  /// Zooms to the selection, asking for it first when there is none. False
  /// when another command is in the way of that.
  bool _zoomToPicked() {
    if (!_canZoomToObjects) return false;
    if (_selection.isNotEmpty) {
      zoomToSelection();
    } else if (!(beforeCommand?.call('ZOOM') ?? false)) {
      startCommand(ZoomObjectCommand(this));
    }
    return true;
  }

  /// CAL, which leaves a command that is running where it is.
  void _startCalculating() {
    if (_command == null) return startCommand(CalculateCommand(this));
    if (_command is CalculateCommand) return;
    _calculating = true;
    notifyListeners();
  }

  /// The sum typed for CAL during another command, which gets the result.
  bool _calculated(CadCommand cmd, String typed) {
    final v = typed.isEmpty ? null : calculate(typed);
    if (v == null && typed.isNotEmpty) {
      _log(strings.historyInvalidInput(typed));
      notifyListeners();
      return false;
    }
    _calculating = false;
    if (v != null) {
      _log('$typed = ${sumLabel(v)}');
      if (!cmd.acceptsText && cmd.value(v)) {
        _settle();
        return true;
      }
    }
    notifyListeners();
    return true;
  }

  void _cancelCommand() {
    _calculating = false;
    _endPicking();
    _removing = false;
    _pointGiven();
    _height = 0;
    if (_command == null) return;
    if (!_command!.done) {
      _log(strings.historyCancel);
      _command!.cancelled();
    }
    _command = null;
  }

  /// Starts [cmd], replacing any command in progress.
  void startCommand(CadCommand cmd) {
    // Viewports go on the sheet.
    if (cmd is ViewportCommand || cmd is ViewportClipCommand) {
      final v = _inside;
      leaveViewport();
      if (v != null && cmd is ViewportClipCommand) select([v]);
    }
    _cancelCommand();
    if (_tool != CadTool.select) {
      _tool = CadTool.select;
      _measureFrom = null;
      _measurement = null;
    }
    _command = cmd;
    _height = cmd.restHeight ?? 0;
    lastCommand = cmd.name;
    _log(strings.historyCommand(cmd.name));
    cmd.started();
    _settle();
    if (_command?.ghost != null) {
      // Shown there at once, with a snap if there is one.
      if (pointer.value case final p?) hover(p.screen ?? toScreen(p.world));
    }
  }

  /// Commands the host app adds, by upper-case name or alias, for what it
  /// shows outside the drawing (a dialog or a page of its own).
  final Map<String, void Function()> hostCommands = {};

  /// Asked before a command starts, by upper-case name or alias, by what the
  /// host app has open over the drawing. True when that has dealt with it, or
  /// it isn't to start. Not asked about zooming.
  bool Function(String name)? beforeCommand;

  /// Runs a typed command name or alias. Returns false when unknown.
  bool runCommand(String name) {
    final n = name.trim().toUpperCase();
    if (_zoomCommand(n)) {
      lastCommand = n;
      return true;
    }
    if (n == 'CAL') {
      _startCalculating();
      return true;
    }
    if (beforeCommand?.call(n) ?? false) return true;
    switch (n) {
      case 'U' || 'UNDO':
        _log(strings.historyCommand('UNDO'));
        final label = undoLabel;
        if (undo()) _log(strings.historyUndid(label ?? ''));
        lastCommand = 'U';
        notifyListeners();
        return true;
      case 'REDO':
        _log(strings.historyCommand('REDO'));
        redo();
        lastCommand = 'REDO';
        notifyListeners();
        return true;
      case 'DI' || 'DIST' || 'MEASUREGEOM':
        _cancelCommand();
        tool = CadTool.measure;
        lastCommand = n;
        return true;
      case 'MS' || 'MSPACE' when editable:
        _cancelCommand();
        _log(strings.historyCommand('MSPACE'));
        lastCommand = n;
        final v = _showing.lastOrNull;
        if (_inside == null && v != null) enterViewport(v);
        if (_inside == null) _log(strings.noteNoViewport);
        notifyListeners();
        return true;
      case 'PS' || 'PSPACE' when editable:
        _cancelCommand();
        _log(strings.historyCommand('PSPACE'));
        lastCommand = n;
        leaveViewport();
        notifyListeners();
        return true;
      case 'FIND':
        _cancelCommand();
        _log(strings.historyCommand('FIND'));
        lastCommand = n;
        openFind();
        return true;
    }
    if (!editable) return false;
    final host = hostCommands[n];
    if (host != null) {
      _cancelCommand();
      _log(strings.historyCommand(n));
      lastCommand = n;
      host();
      notifyListeners();
      return true;
    }
    final cmd = commandFor(n, this);
    if (cmd == null) {
      _log(strings.historyUnknownCommand(n));
      notifyListeners();
      return false;
    }
    startCommand(cmd);
    return true;
  }

  /// The commands that only change the view, which can run during another
  /// (AutoCAD's transparent commands).
  bool _zoomCommand(String name) {
    switch (name) {
      case 'Z' || 'ZOOM':
        tool = CadTool.zoomWindow;
      case 'ZE':
        zoomExtents();
      case 'ZP':
        zoomPrevious();
      case 'ZO':
        if (!_zoomToPicked()) note(strings.promptSelectObjects);
      case 'PAN':
        tool = CadTool.pan;
      default:
        return false;
    }
    return true;
  }

  /// Answers to ZOOM while it waits for a window: Extents or All, Previous,
  /// Object, Window, or a scale such as 2x. Enter leaves it.
  bool _zoomOption(String typed) {
    final t = typed.toUpperCase();
    // It waits for a window already.
    if (t == 'W' || t == 'WINDOW') return true;
    if (t.isEmpty) {
      // Only leaves it.
    } else if (_isOption('Extents', t) || t == 'A' || t == 'ALL') {
      zoomExtents();
    } else if (_isOption('Previous', t)) {
      zoomPrevious();
    } else if (_isOption('Object', t)) {
      if (!_zoomToPicked()) return false;
    } else {
      final by = t.endsWith('X')
          ? calculate(t.substring(0, t.length - 1))
          : null;
      if (by == null || !(by > 0) || !by.isFinite) return false;
      _keepView();
      zoomBy(by);
    }
    tool = defaultTool;
    return true;
  }

  /// Drops a finished command and notifies.
  void _settle() {
    _calculating = false;
    _pointGiven();
    if (_command?.done ?? false) _command = null;
    if (_command == null) _height = 0;
    if (!(_command?.selecting ?? false)) {
      _endPicking();
      _removing = false;
    }
    notifyListeners();
  }

  /// The cursor position with snaps and ortho, for command previews.
  Offset? get cursorWorld => pointer.value?.point;

  /// CAL typed, with AutoCAD's mark for running inside another command or
  /// without, and perhaps the sum on the same line.
  static final _calculator = RegExp(
    r"^'?CAL(?:\s+(.+))?$",
    caseSensitive: false,
  );

  /// Text typed on the command line: a command when none is running, else
  /// a point, a number, a keyword or text for the running command. A sum
  /// does for any number, and is only worked out when nothing runs. Empty
  /// input is Enter.
  bool commandInput(String raw) {
    final cmd = _command;
    var t = raw.trim();
    if (_calculating && cmd != null) return _calculated(cmd, t);
    if (_zooming && _zoomOption(t)) return true;
    if (!(cmd?.acceptsText ?? false)) {
      // AutoCAD's mark for running a command inside another.
      if (t.startsWith("'") && _zoomCommand(t.substring(1).toUpperCase())) {
        return true;
      }
      if (_calculator.firstMatch(t) case final m?) {
        runCommand('CAL');
        return m[1] == null || commandInput(m[1]!);
      }
      if (_tool == CadTool.measure) {
        if (_typedSnap(t)) return true;
        if (editable && t.isNotEmpty && _isOption('Area', t)) {
          return runCommand('AREA');
        }
      }
    }
    if (placingSelection && t.isEmpty) {
      _enterPicking();
      notifyListeners();
      return true;
    }
    final sums = cmd?.acceptsText ?? false ? null : workOutSums(t);
    if (sums != null) {
      _log('$t = ${sums.shown}');
      t = sums.plain;
    }
    if (cmd == null || cmd.selecting) {
      final last = _pickPath.lastOrNull;
      final p = cmd != null || last != null ? parsePoint(t, last) : null;
      if (p != null) {
        _selectAtWorld(p, false);
        return true;
      }
    }
    if (cmd == null) {
      if (sums != null) {
        notifyListeners();
        return true;
      }
      if (t.isEmpty) {
        final last = lastCommand;
        return last != null && runCommand(last);
      }
      return runCommand(t);
    }
    if (cmd.acceptsText) {
      cmd.text(raw);
      _settle();
      return true;
    }
    if (t.isEmpty) {
      cmd.enter();
      _settle();
      return true;
    }
    final p = parsePoint(t, cmd.lastPoint);
    if (p != null) {
      final typed = t.replaceAll(' ', '').split(',').elementAtOrNull(2);
      final z = typed == null ? 0.0 : double.parse(typed);
      if (cmd.inSpace) {
        final last = cmd.lastInSpace?.z ?? 0;
        _height = t.startsWith('@') ? last + z : z;
      } else if (cmd.restHeight case final rest?) {
        _height = typed == null ? rest : z;
      } else if (z != 0) {
        _log(strings.noteHeightIgnored);
      }
      cmd.point(p);
      _settle();
      return true;
    }
    final v = double.tryParse(t);
    if (v != null && cmd.value(v)) {
      _settle();
      return true;
    }
    if (!placingSelection) {
      for (final kw in cmd.keywords) {
        final key = cmd.keyFor(kw);
        if (_isOption(kw, t, key) && cmd.keyword(key)) {
          _settle();
          return true;
        }
      }
    }
    if (cmd.selecting && _selectOption(t)) {
      notifyListeners();
      return true;
    }
    if (_typedSnap(t) || _zoomCommand(t.toUpperCase())) return true;
    // Anything else is refused and the command carries on, even the name of
    // another command: a letter that isn't an option here must not throw
    // away what has been drawn.
    _log(strings.historyInvalidInput(raw.trim()));
    notifyListeners();
    return false;
  }

  /// Enter, Space or right-click in the drawing.
  void enter() => commandInput('');

  /// A click at [screen] with the select tool: goes to the command (a
  /// point, or selection while it collects objects), else takes hold of a
  /// grip, else selects. A [touch] on nothing clears the selection, as
  /// there is no Escape key to do it.
  void tapAt(Offset screen, {bool shift = false, bool touch = false}) {
    final cmd = _command;
    if (_inside != null &&
        cmd == null &&
        !placingSelection &&
        !isInActiveViewport(screen)) {
      // As in AutoCAD, a click goes from one viewport to another.
      openViewport(screen);
      return;
    }
    if (cmd != null && !cmd.selecting && cmd.picksSurface) {
      final hit = _lens?.pick(screen, reach: pickRadius);
      if (hit != null) {
        cmd.surface(hit);
        _settle();
      }
      return;
    }
    if (!shift && beginHandle(screen)) return;
    if (cmd != null && !cmd.selecting) {
      final p = cmd.picksObjects || cmd.picksInside
          ? _lens != null && cmd.picksObjects
                ? _look3d(_lens!, screen)
                : toWorld(screen)
          : _clicked(screen);
      if (p == null) return;
      cmd.point(p);
      _settle();
      return;
    }
    if (cmd == null && !shift && !placingSelection) {
      if (gripAt(screen) case (final e, final g)?) {
        // Not startCommand: Enter doesn't repeat it.
        _command = GripCommand(this, e, g);
        _height = _gripHeight((e, g));
        notifyListeners();
        return;
      }
    }
    selectAt(screen, remove: shift, window: !touch);
  }

  @override
  void dispose() {
    _session.removeListener(_edited);
    _disposed = true;
    for (final image in _images.values) {
      image?.dispose();
    }
    pointer.dispose();
    super.dispose();
  }
}
