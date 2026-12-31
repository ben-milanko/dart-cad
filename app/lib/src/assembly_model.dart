import 'dart:async';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';

import 'parts.dart';

/// A solid part placed in model space.
class ScenePart {
  ScenePart(
    this.insert,
    this.mesh,
    this.place,
    this.number,
    this.design,
    this.name,
  );

  final CadInsert insert;

  /// In the part's own coordinates.
  final TriMesh mesh;
  final Frame3 place;

  /// From 1, in the drawing's order.
  final int number;

  /// The number of the first part that has the same shape.
  final int design;

  /// See [nameOfPart].
  final String? name;
}

/// [e] of [d], which is at [from], at [to].
CadInsert moveInsert(CadDrawing d, CadInsert e, Frame3 from, Frame3 to) {
  final base = d.block(e.block)?.basePoint ?? CadVec3.zero;
  final next = insertAt(e.props, e.block, to, base);
  final by = to.moveFrame(from.inverse);
  return CadInsert(
    e.props,
    block: e.block,
    position: next.position,
    rotation: next.rotation,
    normal: next.normal,
    attributes: [
      for (final a in e.attributes) transformEntity(a, by.matrix) as CadText,
    ],
  );
}

/// Two parts fitted together.
class PartFit {
  const PartFit(this.mate, this.a, this.b);

  final Mate mate;

  /// The part that was moved to [b].
  final ScenePart a, b;
}

/// What the pointer does in the 3D view.
enum AssemblyMode { select, drag, fit }

/// Puts the parts in model space together: moves, turns, copies and fits
/// them, looks for clashes, and counts them. Every change is an ordinary
/// edit of the drawing.
class AssemblyModel extends ChangeNotifier {
  AssemblyModel(this.scene, this.labels)
    : _content = scene.drawing.contentVersion {
    _drawing.changes.addListener(_drawingChanged);
  }

  final CadSceneController scene;

  /// Names for the Undo button.
  final ({
    String move,
    String turn,
    String copy,
    String fit,
    String removeFit,
    String fixed,
  })
  labels;

  CadViewController get _drawing => scene.drawing;

  List<ScenePart>? _parts;
  static final _meshes = Expando<TriMesh>();

  /// Every solid part in model space that is shown.
  List<ScenePart> get parts => _parts ??= () {
    final d = _drawing.drawing;
    final hidden = _drawing.hiddenObjects;
    final out = <ScenePart>[];
    for (final e in d.modelSpace) {
      if (e is! CadInsert || hidden.contains(e) || !e.props.visible) continue;
      if (!_drawing.isLayerVisible(e.props.layer)) continue;
      final block = d.block(e.block);
      if (block == null) continue;
      final place = placeOfInsert(e, block.basePoint);
      if (place == null || e.rows > 1 || e.columns > 1) continue;
      final mesh = _meshes[block] ??= meshOfBlock(block, d.block);
      if (mesh.triangles.isEmpty) continue;
      final same = out
          .where((p) => p.number == p.design)
          .where((p) => p.mesh == mesh || sameShape(p.mesh, mesh) != null)
          .firstOrNull;
      final n = out.length + 1;
      out.add(
        ScenePart(e, mesh, place, n, same?.number ?? n, nameOfPart(block)),
      );
    }
    return out;
  }();

  ScenePart? partOf(CadEntity e) =>
      parts.where((p) => identical(p.insert, e)).firstOrNull;

  /// The selected parts.
  List<ScenePart> get selected => [
    for (final e in _drawing.selection) ?partOf(e),
  ];

  int _content;

  void _drawingChanged() {
    if (_content != _drawing.contentVersion) {
      _content = _drawing.contentVersion;
      _parts = null;
      _kept = null;
      _fits = null;
      _stopChecking();
      _clashes = null;
      _unsure = 0;
      _first = null;
      _refused = false;
    }
    notifyListeners();
  }

  // ---- Moving

  /// The parts that are fitted together or fixed, as the drawing keeps them.
  DrawingAssembly get _assembly =>
      _kept ??= DrawingAssembly.of(_drawing.drawing);
  DrawingAssembly? _kept;

  /// Moves [moved] by [motion] as one edit, with those that are fitted to
  /// them, and keeps them selected. Nothing moves when their fits don't
  /// allow it.
  void _put(List<ScenePart> moved, Frame3 motion, String label) {
    final kept = _assembly;
    final ids = {for (final p in moved) ?kept.idOf(p.insert)};
    final s = kept.assembly.carry(ids, motion);
    _refused = !s.solved;
    if (_refused) {
      notifyListeners();
      return;
    }
    _write(
      kept.withAssembly(s.assembly),
      label,
      loose: {
        for (final p in moved)
          if (kept.idOf(p.insert) == null) p: motion.moveFrame(p.place),
      },
    );
  }

  /// Makes the drawing agree with [next], as one edit.
  void _write(
    DrawingAssembly next,
    String label, {
    Map<ScenePart, Frame3> loose = const {},
  }) {
    final d = _drawing.drawing;
    final selection = [..._drawing.selection];
    final swap = Map<CadEntity, CadEntity>.identity();
    for (final MapEntry(key: part, value: place) in loose.entries) {
      swap[part.insert] = moveInsert(d, part.insert, part.place, place);
    }
    for (final p in next.assembly.parts) {
      final insert = next.inserts[p.id]!;
      final from = placeOfInsert(insert, d.block(insert.block)!.basePoint)!;
      final off =
          (from.origin - p.place.origin).length +
          (from.x - p.place.x).length +
          (from.z - p.place.z).length;
      // Read back from the insert, a place is off by a rounding error.
      if (off > 1e-9 * (1 + p.place.origin.length)) {
        swap[insert] = moveInsert(d, insert, from, p.place);
      }
    }
    final block = next.withInserts(swap).block(d);
    if (swap.isEmpty) {
      if (block == null) return;
      _drawing.session.redefine([block], label: label);
      _drawing.select(selection);
      return;
    }
    _drawing.session.change(
      d.modelSpace,
      replace: swap,
      blocks: [?block],
      label: label,
    );
    _drawing.select([for (final e in selection) swap[e] ?? e]);
  }

  static Frame3 _shift(CadVec3 by) =>
      Frame3(by, Frame3.world.x, Frame3.world.y, Frame3.world.z);

  /// Moves the selected parts.
  void move(CadVec3 by) {
    if (selected.isEmpty || by.length == 0) return;
    _put(selected, _shift(by), labels.move);
  }

  /// Turns the selected parts by [angle] radians about the middle of them.
  void turn(CadVec3 axis, double angle) {
    final chosen = selected;
    if (chosen.isEmpty || angle == 0) return;
    _put(chosen, turnAbout(_middle(chosen), axis, angle), labels.turn);
  }

  static Box3 _box(Iterable<ScenePart> parts) {
    final box = Box3();
    for (final p in parts) {
      for (final q in p.mesh.points) {
        box.add(p.place.movePoint(q));
      }
    }
    return box;
  }

  static CadVec3 _middle(Iterable<ScenePart> parts) => _box(parts).center;

  /// The most copies made at once.
  static const maxCopies = 1000;

  /// Adds [count] copies of the selected parts, each [step] on from the one
  /// before.
  void copy(int count, CadVec3 step) {
    final chosen = selected;
    if (chosen.isEmpty || count < 1 || step.length == 0) return;
    final n = math.min(count, maxCopies);
    _drawing.session.change(
      _drawing.drawing.modelSpace,
      add: [
        for (var i = 1; i <= n; i++)
          for (final p in chosen)
            moveInsert(
              _drawing.drawing,
              p.insert,
              p.place,
              _shift(step * i.toDouble()).moveFrame(p.place),
            ),
      ],
      label: labels.copy,
    );
  }

  // ---- The pointer

  AssemblyMode _mode = AssemblyMode.select;
  AssemblyMode get mode => _mode;
  set mode(AssemblyMode m) {
    if (m == _mode) return;
    _mode = m;
    _first = null;
    _refused = false;
    scene
      ..marks = const []
      ..tool = switch (m) {
        AssemblyMode.select => null,
        AssemblyMode.drag => _DragTool(this),
        AssemblyMode.fit => _FitTool(this),
      };
    notifyListeners();
  }

  /// The part seen at [at], with what is there.
  (ScenePart, CadSceneHit)? _partAt(Offset at, {bool lines = false}) {
    final hit = scene.pick(at, lines: lines);
    final top = hit?.place?.path.first;
    if (top == null) return null;
    final part = partOf(top);
    return part == null ? null : (part, hit!);
  }

  /// The face, hole or edge of a part seen at [at].
  (ScenePart, PartFeature)? _featureAt(Offset at) {
    // Edges are found by the part's shape, since not every part draws them.
    // Just outside a part only a drawn line can be hit.
    final found = _partAt(at) ?? _partAt(at, lines: true);
    if (found == null) return null;
    final (part, hit) = found;
    final p = part.place.inverse.movePoint(hit.point);
    final all = PartFeatures.of(part.mesh);
    final feature =
        _nearestEdge(all, p, 5 / scene.camera.scale) ??
        _nearestFace(
          all,
          p,
          part.place.inverse.moveVector(hit.normal ?? CadVec3.unitZ),
        );
    return feature == null ? null : (part, feature);
  }

  static PartFeature? _nearestEdge(PartFeatures all, CadVec3 p, double reach) {
    PartFeature? best;
    var least = reach;
    for (final f in all.edges) {
      for (final (i, j) in f.edges) {
        final a = all.mesh.points[i], d = all.mesh.points[j] - a;
        final l = d.dot(d);
        final t = l == 0 ? 0.0 : ((p - a).dot(d) / l).clamp(0.0, 1.0);
        final off = (a + d * t - p).length;
        if (off < least) {
          least = off;
          best = f;
        }
      }
    }
    return best;
  }

  static PartFeature? _nearestFace(PartFeatures all, CadVec3 p, CadVec3 n) {
    int? best;
    var least = double.infinity;
    final m = all.mesh;
    for (var i = 0; i < m.triangleCount; i++) {
      final (a, b, c) = m.triangle(i);
      final v = (b - a).cross(c - a), area = v.dot(v);
      if (area == 0) continue;
      final off = ((p - a).dot(v) / math.sqrt(area)).abs();
      if (off >= least || v.dot(n).abs() < 0.5 * math.sqrt(area)) continue;
      // Within its sides, give or take a hair.
      final slack = -1e-6 * area;
      if ((b - a).cross(p - a).dot(v) < slack ||
          (c - b).cross(p - b).dot(v) < slack ||
          (a - c).cross(p - c).dot(v) < slack) {
        continue;
      }
      least = off;
      best = i;
    }
    return best == null ? null : all.faceOf(best);
  }

  static const _pointed = 0xFF9800, _chosen = 0x2E9E5B;

  CadSceneMark _mark(ScenePart part, PartFeature f, int color) {
    final m = part.mesh;
    CadVec3 at(int i) => part.place.movePoint(m.points[i]);
    return CadSceneMark(
      triangles: [
        for (final t in f.triangles)
          for (var k = 0; k < 3; k++) at(m.triangles[t * 3 + k]),
      ],
      lines: [
        for (final (a, b) in f.edges) ...[at(a), at(b)],
      ],
      color: color,
      opacity: 0.6,
      lineWidth: 4,
    );
  }

  // ---- Fitting parts together

  (ScenePart, PartFeature)? _first;

  /// The part being fitted, once a place on it has been picked.
  ScenePart? get fitting => _first?.$1;

  /// Which parts are fitted together, and how.
  List<PartFit> get fits => _fits ??= () {
    final byId = {for (final p in parts) ?_assembly.idOf(p.insert): p};
    return [
      for (final m in _assembly.assembly.mates)
        // Parts on a hidden layer aren't among them.
        if (byId[m.a.part] case final a?)
          if (byId[m.b.part] case final b?) PartFit(m, a, b),
    ];
  }();
  List<PartFit>? _fits;

  /// The fit that [distance] and [flip] change: the last one made or
  /// chosen.
  PartFit? get current => fits.where((f) => f.mate.id == _current).firstOrNull;
  int? _current;
  set current(PartFit? f) {
    _current = f?.mate.id;
    if (f != null) _drawing.select([f.a.insert, f.b.insert]);
    notifyListeners();
  }

  /// How far apart the current fit keeps the two.
  double get distance => current?.mate.value ?? 0;
  set distance(double d) {
    final m = current?.mate;
    if (m == null || d == m.value) return;
    _fit(_assembly.assembly.replaceMate(m.copyWith(value: d)), m.id);
  }

  /// Turns the part of the current fit the other way round.
  void flip() {
    final m = current?.mate;
    if (m == null) return;
    _fit(_assembly.assembly.replaceMate(m.copyWith(aligned: !m.aligned)), m.id);
  }

  /// Lets go of two parts, which stay where they are.
  void removeFit(PartFit f) => _write(
    _assembly.withAssembly(_assembly.assembly.removeMate(f.mate.id)),
    labels.removeFit,
  );

  bool isFixed(ScenePart p) => switch (_assembly.idOf(p.insert)) {
    null => false,
    final id => _assembly.assembly.part(id)!.held,
  };

  /// Whether every selected part stays where it is when others are fitted
  /// to it or moved.
  bool get fixed => selected.isNotEmpty && selected.every(isFixed);
  set fixed(bool held) {
    var next = _assembly;
    for (final p in selected) {
      final (more, id) = next.having(_drawing.drawing, p.insert);
      final part = more.assembly.part(id)!;
      next = more.withAssembly(
        more.assembly.replace(part.copyWith(held: held)),
      );
    }
    _write(next, labels.fixed);
  }

  /// Whether what was last tried isn't possible with the fits there are.
  bool get refused => _refused;
  bool _refused = false;

  /// Back to picking the first place.
  void _letGo() {
    _first = null;
    scene.marks = const [];
    notifyListeners();
  }

  void _pick(Offset at) {
    final found = _featureAt(at);
    _refused = false;
    if (found == null) {
      _letGo();
      return;
    }
    final (part, feature) = found;
    final first = _first;
    if (first == null || identical(first.$1.insert, part.insert)) {
      _first = found;
      scene.marks = [_mark(part, feature, _chosen)];
      notifyListeners();
      return;
    }
    fitAnchors(first.$1, first.$2.anchor, part, feature.anchor);
  }

  /// Fit two features expressed in their respective block coordinates.
  void fitAnchors(
    ScenePart a,
    MateAnchor from,
    ScenePart b,
    MateAnchor target,
  ) {
    final d = _drawing.drawing;
    final (one, moving) = _assembly.having(d, a.insert);
    final (both, to) = one.having(d, b.insert);
    final id = both.assembly.nextId;
    _fit(
      both.assembly.addMate(
        MateKind.touch,
        MateEnd(moving, from),
        MateEnd(to, target),
      ),
      id,
      parts: both,
      isNew: true,
    );
    _letGo();
  }

  /// Makes [wanted] true by moving the part of the mate with this [id], and
  /// others only if that isn't enough. Nothing moves when it can't be.
  void _fit(
    Assembly wanted,
    int id, {
    DrawingAssembly? parts,
    bool isNew = false,
  }) {
    final mate = wanted.mates.firstWhere((m) => m.id == id);
    bool held(MateEnd e) => wanted.part(e.part)!.held;
    final moving = held(mate.a) && !held(mate.b) ? mate.b.part : mate.a.part;
    // A shaft in its hole may go in either way round if the parts don't fit
    // otherwise, and so may a new fit.
    final free = [
      for (final m in wanted.mates)
        if (m.id != id &&
            (m.a.part == moving || m.b.part == moving) &&
            m.a.anchor.kind == AnchorKind.axis &&
            m.b.anchor.kind == AnchorKind.axis)
          m,
      if (isNew) mate,
    ].take(5).toList();
    for (var turned = 0; turned < 1 << free.length; turned++) {
      var tried = wanted;
      for (final (k, m) in free.indexed) {
        if (turned >> k & 1 == 1) {
          tried = tried.replaceMate(m.copyWith(aligned: !m.aligned));
        }
      }
      final s = tried.solveMoving({moving});
      if (!s.solved) continue;
      _current = id;
      _write((parts ?? _assembly).withAssembly(s.assembly), labels.fit);
      return;
    }
    _refused = true;
    notifyListeners();
  }

  // ---- Clashes

  /// Overlapping parts, with how deep, or null when not checked since the
  /// last change.
  List<(ScenePart, ScenePart, Clash)>? get clashes => _clashes;
  List<(ScenePart, ScenePart, Clash)>? _clashes;

  /// How many parts have gaps in their surface, so that the answer isn't
  /// certain for them.
  int get unsure => _unsure;
  int _unsure = 0;

  /// How far the check has got, 0 to 1, or null when none is running.
  double? get checking => _checking;
  double? _checking;
  int _run = 0;

  void _stopChecking() {
    _run++;
    _checking = null;
  }

  Future<void> checkClashes() async {
    _stopChecking();
    final run = _run;
    final all = parts;
    _clashes = null;
    _checking = 0;
    scene.tints = const {};
    notifyListeners();
    // A tenth of a millimetre, in the drawing's units.
    final checker = ClashChecker([
      for (final p in all) (p.mesh, p.place),
    ], tolerance: 0.1 * unitsPerMm(_drawing.drawing.units));
    final found = <(ScenePart, ScenePart, Clash)>[];
    final clock = Stopwatch()..start();
    // Let the window breathe between pairs.
    Future<bool> pause() async {
      await Future<void>.delayed(Duration.zero);
      clock.reset();
      return _run == run;
    }

    if (!await pause()) return;
    final pairs = checker.candidates;
    for (final (i, (a, b)) in pairs.indexed) {
      if (checker.check(a, b) case final c?) found.add((all[a], all[b], c));
      if (clock.elapsedMilliseconds > 30) {
        _checking = (i + 1) / pairs.length;
        notifyListeners();
        if (!await pause()) return;
      }
    }
    found.sort((p, q) => q.$3.depth.compareTo(p.$3.depth));
    _unsure = checker.open.length;
    _checking = null;
    _clashes = found;
    _tint(found.expand((c) => [c.$1, c.$2]));
    notifyListeners();
  }

  void _tint(Iterable<ScenePart> parts) {
    final red = Set<CadEntity>.identity()
      ..addAll([for (final p in parts) p.insert]);
    scene.tints = {
      for (final i in scene.scene.items)
        if (i.place case final p? when red.contains(p.path.first))
          _top(p): 0xD9534F,
    };
  }

  static CadPlace _top(CadPlace p) => switch (p.parent) {
    null => p,
    final up => _top(up),
  };

  /// Looks at one clash up close.
  void show(Clash c, ScenePart a, ScenePart b) {
    _tint([a, b]);
    final size = math.max(c.box.diagonal, c.depth * 20);
    scene.camera = scene.camera.copyWith(
      target: c.box.center,
      scale: math.max(scene.camera.scale, 200 / math.max(size, 1e-9)),
    );
  }

  /// The parts list as text for a spreadsheet, with [heads] over it.
  String partsAsText(List<String> heads, String Function(ScenePart) name) {
    String cell(String s) =>
        s.contains(RegExp('[\t\n"]')) ? '"${s.replaceAll('"', '""')}"' : s;
    return [
      heads.map(cell).join('\t'),
      for (final (n, (part, count, size)) in partsCounted.indexed)
        [
          '${n + 1}',
          cell(name(part)),
          '$count',
          for (final v in size) v.toStringAsFixed(1),
        ].join('\t'),
    ].join('\n');
  }

  /// One of each part, how many there are, and its size, largest side
  /// first.
  List<(ScenePart, int, List<double>)> get partsCounted {
    final counts = <int, int>{};
    for (final p in parts) {
      counts[p.design] = (counts[p.design] ?? 0) + 1;
    }
    return [
      for (final MapEntry(key: design, value: n) in counts.entries)
        () {
          final part = parts[design - 1];
          final (lo, hi) = part.mesh.bounds;
          final d = hi - lo;
          return (part, n, [d.x, d.y, d.z]..sort((a, b) => b.compareTo(a)));
        }(),
    ];
  }

  void selectAll(ScenePart like) => _drawing.select([
    for (final p in parts)
      if (p.design == like.design) p.insert,
  ]);

  @override
  void dispose() {
    _stopChecking();
    _drawing.changes.removeListener(_drawingChanged);
    scene
      ..tool = null
      ..marks = const []
      ..tints = const {};
    super.dispose();
  }
}

/// Picks a place on one part, then where on another it goes.
class _FitTool extends CadSceneTool {
  _FitTool(this.model);

  final AssemblyModel model;

  @override
  void tap(Offset at) => model._pick(at);

  @override
  void hover(Offset? at) {
    final found = at == null ? null : model._featureAt(at);
    model.scene.marks = [
      if (model._first case (final p, final f))
        model._mark(p, f, AssemblyModel._chosen),
      if (found case (final p, final f))
        model._mark(p, f, AssemblyModel._pointed),
    ];
  }
}

/// Slides a part, or all that are selected with it, along the face it was
/// taken by.
class _DragTool extends CadSceneTool {
  _DragTool(this.model);

  final AssemblyModel model;

  Offset _from = Offset.zero;
  CadVec3 _normal = CadVec3.unitZ;
  CadVec3 _by = CadVec3.zero;
  List<CadPlace> _places = const [];
  List<ScenePart> _parts = const [];

  @override
  void tap(Offset at) {
    final found = model._partAt(at);
    model._drawing.select([?found?.$1.insert]);
  }

  @override
  bool dragStart(Offset at) {
    final found = model._partAt(at);
    if (found == null) return false;
    final (part, hit) = found;
    if (!model.selected.contains(part)) model._drawing.select([part.insert]);
    _parts = model.selected;
    final inserts = Set<CadEntity>.identity()
      ..addAll([for (final p in _parts) p.insert]);
    _places = {
      for (final i in model.scene.scene.items)
        if (i.place case final p? when inserts.contains(p.path.first))
          AssemblyModel._top(p),
    }.toList();
    _from = at;
    _by = CadVec3.zero;
    final back = model.scene.camera.backAxis;
    final n = hit.normal ?? back;
    // Along a face seen nearly edge-on a pixel would be a mile.
    _normal = n.dot(back).abs() < 0.2 ? back : n;
    return true;
  }

  @override
  void dragUpdate(Offset at) {
    final c = model.scene.camera;
    final d =
        c.rightAxis * ((at.dx - _from.dx) / c.scale) -
        c.upAxis * ((at.dy - _from.dy) / c.scale);
    // Where the line of sight meets the plane of the face.
    _by = d - c.backAxis * (d.dot(_normal) / c.backAxis.dot(_normal));
    for (final p in _places) {
      model.scene.movePlace(p, CadMatrix.translation(_by.x, _by.y, _by.z));
    }
  }

  @override
  void dragEnd() {
    if (_by.length == 0) return;
    model._put(_parts, AssemblyModel._shift(_by), model.labels.move);
    if (model.refused) {
      for (final p in _places) {
        model.scene.movePlace(p, null);
      }
    }
  }
}
