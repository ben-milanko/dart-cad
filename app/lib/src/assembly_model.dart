import 'dart:async';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';

import 'outlines.dart';

/// A solid part placed in model space.
class ScenePart {
  ScenePart(this.insert, this.mesh, this.place, this.number, this.design);

  final CadInsert insert;

  /// In the part's own coordinates.
  final TriMesh mesh;
  final Frame3 place;

  /// From 1, in the drawing's order.
  final int number;

  /// The number of the first part that has the same shape.
  final int design;

  /// Name of its block, unless a program made that up.
  String? get name => insert.block.startsWith('*') ? null : insert.block;
}

/// Two places on parts brought together.
class _Join {
  _Join(this.moving, this.a, this.to, this.b);

  /// Which parts, by the numbers [AssemblyModel] gives them.
  final int moving, to;
  final MateAnchor a, b;
  double distance = 0;

  /// Which way round the two are, once Flip has settled it.
  bool? aligned;

  /// Which way round they are now.
  bool isAligned = false;

  bool get isFaces => a.kind == AnchorKind.plane && b.kind == AnchorKind.plane;
}

/// What the pointer does in the 3D view.
enum AssemblyMode { select, drag, fit }

/// Puts the parts in model space together: moves, turns, copies and fits
/// them, looks for clashes, and counts them. Every change is an ordinary
/// edit of the drawing.
class AssemblyModel extends ChangeNotifier {
  AssemblyModel(this.scene, this.labels)
    : _content = scene.drawing.contentVersion {
    _drawing.addListener(_drawingChanged);
  }

  final CadSceneController scene;

  /// Names for the Undo button.
  final ({String move, String turn, String copy, String fit}) labels;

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
      out.add(ScenePart(e, mesh, place, n, same?.number ?? n));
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
      _stopChecking();
      _clashes = null;
      _unsure = 0;
      if (!_committing) _forget();
    }
    notifyListeners();
  }

  // ---- Moving

  bool _committing = false;

  /// Puts parts elsewhere, as one edit, and keeps them selected.
  void _put(Map<ScenePart, Frame3> places, String label) {
    final selection = _drawing.selection;
    final swap = Map<CadEntity, CadEntity>.identity();
    for (final MapEntry(key: part, value: place) in places.entries) {
      swap[part.insert] = _moved(part.insert, part.place, place);
    }
    _commit(() {
      _drawing.session.change(
        _drawing.drawing.modelSpace,
        replace: swap,
        label: label,
      );
      _drawing.select([for (final e in selection) swap[e] ?? e]);
    });
    for (final MapEntry(:key, :value) in _known.entries.toList()) {
      if (swap[value] case final CadInsert e) _known[key] = e;
    }
    notifyListeners();
  }

  void _commit(VoidCallback act) {
    _committing = true;
    try {
      act();
    } finally {
      _committing = false;
    }
  }

  /// [e], which is at [from], at [to].
  CadInsert _moved(CadInsert e, Frame3 from, Frame3 to) {
    final base = _drawing.drawing.block(e.block)?.basePoint ?? CadVec3.zero;
    final next = insertAt(e.props, e.block, to, base);
    final by = to.moveFrame(from.inverse);
    return CadInsert(
      e.props,
      block: e.block,
      position: next.position,
      rotation: next.rotation,
      normal: next.normal,
      attributes: [
        for (final a in e.attributes)
          transformEntity(a, _matrix(by)) as CadText,
      ],
    );
  }

  static CadMatrix _matrix(Frame3 f) => CadMatrix(
    f.x.x,
    f.y.x,
    f.z.x,
    f.origin.x,
    f.x.y,
    f.y.y,
    f.z.y,
    f.origin.y,
    f.x.z,
    f.y.z,
    f.z.z,
    f.origin.z,
  );

  static Frame3 _shift(CadVec3 by) =>
      Frame3(by, Frame3.world.x, Frame3.world.y, Frame3.world.z);

  /// Moves the selected parts.
  void move(CadVec3 by) {
    if (selected.isEmpty || by.length == 0) return;
    _put({
      for (final p in selected) p: _shift(by).moveFrame(p.place),
    }, labels.move);
  }

  /// Turns the selected parts by [angle] radians about the middle of them.
  void turn(CadVec3 axis, double angle) {
    final chosen = selected;
    if (chosen.isEmpty || angle == 0) return;
    final motion = turnAbout(_middle(chosen), axis, angle);
    _put({for (final p in chosen) p: motion.moveFrame(p.place)}, labels.turn);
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
            _moved(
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
    _forget();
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

  /// Parts by a number that stays when they move.
  final _known = <int, CadInsert>{};
  final _joins = <_Join>[];
  var _nextKnown = 1;

  (ScenePart, PartFeature)? _first;

  /// The part being fitted, once a place on it has been picked.
  ScenePart? get fitting => _first?.$1;

  /// Whether the last fit can still be changed.
  bool get canAdjust => _joins.isNotEmpty;

  /// How far apart the last fit keeps the two.
  double get distance => _joins.lastOrNull?.distance ?? 0;
  set distance(double d) {
    final j = _joins.lastOrNull;
    if (j == null || d == j.distance) return;
    final before = j.distance;
    j.distance = d;
    if (!_fit()) j.distance = before;
    notifyListeners();
  }

  /// Turns the part that was fitted last the other way round.
  void flip() {
    final j = _joins.lastOrNull;
    if (j == null) return;
    final before = j.aligned;
    j.aligned = !j.isAligned;
    if (!_fit()) j.aligned = before;
    notifyListeners();
  }

  /// Whether the last fit was impossible together with those before it.
  bool get refused => _refused;
  bool _refused = false;

  void _forget() {
    _joins.clear();
    _known.clear();
    _first = null;
    _refused = false;
  }

  /// Back to picking the first place.
  void _letGo() {
    _first = null;
    scene.marks = const [];
    notifyListeners();
  }

  int _numberOf(ScenePart p) {
    for (final MapEntry(:key, :value) in _known.entries) {
      if (identical(value, p.insert)) return key;
    }
    _known[_nextKnown] = p.insert;
    return _nextKnown++;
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
    final moving = _numberOf(first.$1);
    // Fitting another part starts afresh; the same one keeps what it has.
    _joins.removeWhere((j) => j.moving != moving);
    final join = _Join(
      moving,
      first.$2.anchor,
      _numberOf(part),
      feature.anchor,
    );
    _joins.add(join);
    if (!_fit()) _joins.removeLast();
    _letGo();
  }

  /// Moves the part so that all its joins hold. False, and nothing moves,
  /// when they can't.
  bool _fit() {
    final moving = _joins.last.moving;
    ScenePart? known(int n) => _known[n] == null ? null : partOf(_known[n]!);
    final part = known(moving);
    if (part == null) return false;
    var a = const Assembly().add(
      block: 'moving',
      place: part.place,
      held: false,
    );
    final ids = {moving: a.parts.first.id};
    for (final j in _joins) {
      final to = known(j.to);
      if (to == null) return false;
      if (!ids.containsKey(j.to)) {
        ids[j.to] = a.nextId;
        a = a.add(block: 'other', place: to.place, held: true);
      }
      a = a.addMate(
        MateKind.touch,
        MateEnd(ids[moving]!, j.a),
        MateEnd(ids[j.to]!, j.b),
        value: j.distance,
        aligned: j.aligned,
      );
    }
    // In the order of the joins. Those that Flip hasn't settled may go
    // either way round if the parts don't fit otherwise, holes before faces.
    final mates = a.mates;
    final free = [
      for (final faces in [false, true])
        for (final (i, j) in _joins.indexed)
          if (j.aligned == null && j.isFaces == faces) mates[i],
    ].take(5).toList();
    AssemblySolution? solution;
    for (var turned = 0; turned < 1 << free.length; turned++) {
      var tried = a;
      for (final (k, m) in free.indexed) {
        if (turned >> k & 1 == 1) {
          tried = tried.replaceMate(m.copyWith(aligned: !m.aligned));
        }
      }
      final s = tried.solve(moving: {ids[moving]!});
      if (s.solved) {
        solution = s;
        break;
      }
    }
    final s = solution;
    _refused = s == null;
    if (s == null) return false;
    for (final (i, j) in _joins.indexed) {
      j.isAligned = s.assembly.mates[i].aligned;
    }
    final place = s.assembly.part(ids[moving]!)!.place;
    if (!identical(place, part.place)) _put({part: place}, labels.fit);
    return true;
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
    _drawing.removeListener(_drawingChanged);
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
    model._put({
      for (final p in _parts) p: AssemblyModel._shift(_by).moveFrame(p.place),
    }, model.labels.move);
  }
}
