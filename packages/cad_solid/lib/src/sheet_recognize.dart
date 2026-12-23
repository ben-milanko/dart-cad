import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'frame.dart';
import 'mesh.dart';
import 'profile.dart';
import 'sheet_metal.dart';
import 'sheet_trace.dart';

/// Why [recognizeSheetMetal] found no part.
enum SheetRecognitionProblem {
  /// The faces leave gaps, so they don't enclose a solid.
  open('It has gaps between its faces'),

  /// More than one separate body.
  severalBodies('It is more than one solid'),

  /// No two flat faces are the two sides of a sheet.
  noSheet('It is not a sheet of even thickness'),

  /// The bends join pieces in a ring, or two pieces twice, so it can't be
  /// unfolded.
  ring('Its bends join up in a ring, so it can\'t be unfolded'),

  /// The sheet metal part that fits best isn't the same shape: something
  /// was milled, countersunk, stamped or welded on, for example.
  otherShape('It has a shape that bends and holes in a sheet can\'t make');

  const SheetRecognitionProblem(this.reason);

  /// In English, for messages.
  final String reason;
}

/// What [recognizeSheetMetal] made of a solid: a [part] and where it lies,
/// or the [problem].
class SheetRecognition {
  const SheetRecognition._(
    SheetMetalPart this.part,
    Frame3 this.frame, {
    this.squared = false,
  }) : problem = null;
  const SheetRecognition._failed(SheetRecognitionProblem this.problem)
    : part = null,
      frame = null,
      squared = false;

  final SheetMetalPart? part;

  /// Takes the part's coordinates to the solid's.
  final Frame3? frame;
  final SheetRecognitionProblem? problem;

  /// Whether walls of the solid are cut slanting through the sheet, to meet
  /// all the way at a corner. The [part] has them cut square, as wide as
  /// their inner side.
  final bool squared;
}

/// Finds the sheet metal part that has the shape of a solid given by its
/// [surfaces], each one flat or curved face as triangles or other convex
/// facets.
///
/// Flat faces a constant distance apart are the pieces, and pairs of
/// cylinders on one axis between them are the bends. The part is then folded
/// and compared with the solid, so a part that comes back has its shape to
/// within [tolerance]. How it was drawn, and how much its bends stretch,
/// can't be seen: [rule] says the latter. It is 0.4 of the thickness unless
/// given, as in nanoCAD.
///
/// A solid that was unfolded still has the strips that were its bends. Only
/// its [history] tells which way they went, and with that the part has its
/// flanges, all of them [SheetFlange.unbent].
SheetRecognition recognizeSheetMetal(
  List<CadSurface> surfaces, {
  BendRule rule = const KFactorRule(0.4),
  double tolerance = 0.01,
  List<CadFeature> history = const [],
}) {
  try {
    final solid = _Recognizer(surfaces, rule, tolerance);
    final found = solid.find();
    if (found.part!.flanges.isEmpty &&
        history.any((s) => s.kind == CadFeatureKind.bend)) {
      if (_unfolded(surfaces, rule, tolerance, history) case final unfolded?) {
        return unfolded;
      }
    }
    solid.compare(found);
    return found;
  } on _Unfit catch (e) {
    if (e.problem == SheetRecognitionProblem.otherShape) {
      if (_squared(surfaces, rule, tolerance) case final found?) return found;
    }
    return SheetRecognition._failed(e.problem);
  } on SheetMetalException {
    return const SheetRecognition._failed(SheetRecognitionProblem.otherShape);
  }
}

/// The part once slanted ends of its walls are cut square, or null when that
/// isn't what is odd about it.
SheetRecognition? _squared(
  List<CadSurface> surfaces,
  BendRule rule,
  double tolerance,
) {
  try {
    final square = _Recognizer(surfaces, rule, tolerance).squared();
    if (square == null) return null;
    final found = _Recognizer(square, rule, tolerance).run();
    return SheetRecognition._(found.part!, found.frame!, squared: true);
  } on Exception {
    return null;
  }
}

/// The part whose flat shape is a solid, or null when [history] doesn't say
/// how it was folded.
SheetRecognition? _unfolded(
  List<CadSurface> surfaces,
  BendRule rule,
  double tolerance,
  List<CadFeature> history,
) {
  try {
    CadVec3? middle;
    // The second time it starts from the same piece as the history.
    for (var again = false; ; again = true) {
      final solid = _Recognizer(
        surfaces,
        rule,
        tolerance,
        steps: [
          for (final s in history)
            if (s.kind == CadFeatureKind.bend) s,
        ],
        root: middle,
      );
      final found = solid.find();
      final part = found.part!, frame = found.frame!;
      final trace = traceBends(part, frame, history, flat: true);
      if (trace == null) return null;
      if (!again && trace.base.isNotEmpty) {
        final outline = part.outlineAt(trace.base);
        final at = part.frameAt(trace.base);
        final sum = outline.fold(
          CadVec3.zero,
          (s, v) => s + at.at(v.x, v.y, part.thickness),
        );
        middle = frame.movePoint(sum * (1 / outline.length));
        continue;
      }
      solid.compare(found);
      final bends = {
        for (final list in trace.bends.values)
          for (final b in list) b.path.join('.'): b,
      };
      List<SheetFlange> bent(List<SheetFlange> flanges, List<int> path) => [
        for (final (i, f) in flanges.indexed)
          if (bends[[...path, i].join('.')] case final b?)
            f.copyWith(
              down: b.down,
              angle: b.angle,
              radius: b.radius,
              flanges: bent(f.flanges, [...path, i]),
            ),
      ];
      return SheetRecognition._(
        part.copyWith(flanges: bent(part.flanges, const [])),
        frame,
      );
    }
  } on Exception {
    // It is still a plate.
    return null;
  }
}

class _Unfit implements Exception {
  const _Unfit(this.problem);
  final SheetRecognitionProblem problem;
}

/// A cylinder that a curved face lies on.
class _Cylinder {
  _Cylinder(this.axis, this.center, this.radius, {required this.convex});

  final CadVec3 axis;

  /// The point of the axis nearest the origin.
  final CadVec3 center;
  final double radius;

  /// Whether the solid is on the inside.
  final bool convex;
}

class _Face {
  _Face(this.corners, this.normals, this.area);

  /// Point numbers round each facet, and the facets' normals.
  final List<List<int>> corners;
  final List<CadVec3> normals;
  double area;

  /// The outward normal of a flat face.
  CadVec3? normal;
  _Cylinder? cylinder;

  /// What was bent before it was unfolded, when this is a flat bend: its
  /// angle and inside radius.
  ({double angle, double radius})? strip;

  /// The edges round it, each closed, material on the left. An edge is
  /// named by its first point; [_Recognizer.across] gives the other face.
  List<List<int>> loops = const [];
}

/// Part of a face's edge where one other face meets it.
class _Side {
  _Side(this.points, this.other);

  final List<int> points;
  final _Face other;
}

/// A bend seen from the piece it leaves.
class _Fold {
  _Fold(this.side, this.angle, this.radius, this.far, {required this.down});

  final _Side side;
  final double angle, radius;
  final bool down;

  /// The top face of the piece beyond.
  final _Face far;
}

class _Recognizer {
  _Recognizer(
    this.surfaces,
    this.rule,
    this.tolerance, {
    this.steps = const [],
    this.root,
  });

  final List<CadSurface> surfaces;
  final BendRule rule;
  final double tolerance;

  /// The bends of the history of an unfolded part.
  final List<CadFeature> steps;

  /// The middle of the corners of the piece to start from.
  final CadVec3? root;

  late final TriMesh mesh;
  List<CadVec3> get points => mesh.points;
  final faces = <_Face>[];
  final across = <(int, int), _Face>{};
  late double thickness;
  final under = <_Face, _Face>{};
  final used = <_Face>{};

  /// The top faces of the bends.
  final bendTops = <_Face>{};
  final radii = <double, double>{};

  SheetRecognition run() {
    final found = find();
    compare(found);
    return found;
  }

  /// The part that the solid seems to be. Only [compare] tells whether it is.
  SheetRecognition find() {
    _weld();
    _classify();
    _pairFaces();
    final pieces = under.keys.where((f) => f.strip == null);
    if (pieces.isEmpty) throw const _Unfit(SheetRecognitionProblem.noSheet);
    final top = root == null
        ? pieces.reduce((a, b) => a.area >= b.area ? a : b)
        : pieces.reduce((a, b) => _off(a) <= _off(b) ? a : b);
    var start = top;
    // Most bends going up reads best.
    final folds = _folds(top);
    if (folds.where((f) => f.down).length * 2 > folds.length) {
      start = under[top]!;
    }
    final side = _sides(start, _outer(start)).firstWhere(
      (s) => s.points.length == 2,
      orElse: () => _sides(start, _outer(start)).first,
    );
    // Along that side, or the first bit of a round one.
    final a = points[side.points[0]], b = points[side.points[1]];
    final normal = start.normal!;
    final frame = frameAt(a - normal * thickness, normal, b - a);
    final piece = _piece(start, frame, null);
    var common = thickness, width = 0.0;
    radii.forEach((r, w) {
      if (w > width) (common, width) = (r, w);
    });
    final part = SheetMetalPart(
      outline: piece.outline,
      thickness: thickness,
      radius: common,
      rule: rule,
      holes: piece.holes,
      flanges: piece.flanges,
    );
    return SheetRecognition._(part, frame);
  }

  /// How far the corners of [face] are from being round [root].
  double _off(_Face face) {
    final rim = _outer(face);
    final sum = rim.fold(CadVec3.zero, (s, i) => s + points[i]);
    return (sum * (1 / rim.length) - root!).length;
  }

  void _weld() {
    final b = MeshBuilder(weld: tolerance / 10);
    for (final s in surfaces) {
      b.nextFace();
      for (final f in s.faces) {
        for (var i = 2; i < f.length; i++) {
          b.triangle(s.points[f[0]], s.points[f[i - 1]], s.points[f[i]]);
        }
      }
    }
    mesh = b.build();
    if (mesh.triangleCount == 0 || !mesh.isClosed) {
      throw const _Unfit(SheetRecognitionProblem.open);
    }
  }

  /// Splits the mesh back into faces, and says which are flat and which are
  /// cylinders.
  void _classify() {
    final corners = <int, List<List<int>>>{};
    final normals = <int, List<CadVec3>>{};
    final areas = <int, double>{};
    // A solid stored inside out is turned round.
    final flip = mesh.volume < 0;
    for (var i = 0; i < mesh.triangleCount; i++) {
      final t = mesh.triangles;
      final f = mesh.faces[i];
      final (a, b, c) = mesh.triangle(i);
      final n = (b - a).cross(c - a);
      if (n.length < 1e-12) continue;
      final (q, r) = flip ? (2, 1) : (1, 2);
      (corners[f] ??= []).add([t[i * 3], t[i * 3 + q], t[i * 3 + r]]);
      (normals[f] ??= []).add(n.normalized() * (flip ? -1 : 1));
      areas[f] = (areas[f] ?? 0) + n.length / 2;
    }
    final parts = <_Face>[];
    for (final f in corners.keys) {
      final face = _Face(corners[f]!, normals[f]!, areas[f]!);
      parts.add(face);
      final next = _edgesOf(face);
      final first = face.normals.first;
      if (face.normals.every((n) => n.dot(first) > 1 - 1e-7)) {
        face.normal = first;
      } else {
        face.cylinder = _cylinder(face, next);
      }
    }
    if (steps.isNotEmpty) _findStrips(parts);
    // A face stored in pieces becomes one.
    final into = <_Face, _Face>{};
    _Face whole(_Face f) {
      while (into[f] != null) {
        f = into[f]!;
      }
      return f;
    }

    for (final MapEntry(key: (a, b), value: f) in across.entries) {
      final other = _beyond(a, b);
      final p = whole(f), q = whole(other);
      if (p != q && _continues(f, other)) into[q] = p;
    }
    for (final f in parts) {
      final all = whole(f);
      if (all == f) {
        faces.add(f);
      } else {
        all.corners.addAll(f.corners);
        all.normals.addAll(f.normals);
        all.area += f.area;
      }
    }
    if (!_connected()) {
      throw const _Unfit(SheetRecognitionProblem.severalBodies);
    }
    across.clear();
    for (final f in faces) {
      final next = _edgesOf(f);
      f.loops = [
        for (final start in next.keys)
          if (next[start]!.isNotEmpty) _trace(next, start),
      ];
    }
  }

  /// The face on the other side of an edge from the one it is named by.
  _Face _beyond(int a, int b) =>
      across[(b, a)] ?? (throw const _Unfit(SheetRecognitionProblem.open));

  bool _connected() {
    final beside = <_Face, Set<_Face>>{};
    across.forEach(
      (edge, f) => (beside[f] ??= {}).add(_beyond(edge.$1, edge.$2)),
    );
    // Such as a ball, which is all one face.
    if (beside.isEmpty) throw const _Unfit(SheetRecognitionProblem.noSheet);
    final reached = {beside.keys.first};
    final todo = [...reached];
    while (todo.isNotEmpty) {
      for (final f in beside[todo.removeLast()]!) {
        if (reached.add(f)) todo.add(f);
      }
    }
    return reached.length == beside.length;
  }

  /// Notes the edges round [face] in [across], and returns the points that
  /// follow each point.
  Map<int, List<int>> _edgesOf(_Face face) {
    final next = <int, List<int>>{};
    final own = {
      for (final t in face.corners)
        for (var i = 0; i < 3; i++) (t[i], t[(i + 1) % 3]),
    };
    for (final (a, b) in own) {
      if (own.contains((b, a))) continue;
      across[(a, b)] = face;
      (next[a] ??= []).add(b);
    }
    return next;
  }

  /// Marks the flat faces that are as wide as one of the bends in [steps]
  /// is long, with more of the sheet along both sides.
  void _findStrips(List<_Face> parts) {
    final beside = <_Face, List<(int, int)>>{};
    for (final MapEntry(key: (a, b), value: f) in across.entries) {
      final n = f.normal, m = _beyond(a, b).normal;
      if (n != null && m != null && n.dot(m) > 1 - 1e-7) {
        (beside[f] ??= []).add((a, b));
      }
    }
    beside.forEach((face, edges) {
      // All of it is flat, so it is as thick as it goes back.
      final n = face.normal!, top = points[face.corners.first.first];
      final thick = points.fold(0.0, (m, p) => math.max(m, n.dot(top - p)));
      if (thick <= tolerance) return;
      for (final (a, b) in edges) {
        final along = (points[b] - points[a]).normalized();
        final out = along.cross(face.normal!);
        final reach = [
          for (final t in face.corners)
            for (final i in t) (points[i] - points[a]).dot(out),
        ];
        final width = -reach.reduce(math.min);
        if (reach.any((d) => d > tolerance)) continue;
        final opposite = edges.any((e) {
          final (c, d) = e;
          return (points[d] - points[c]).normalized().dot(along) < -1 + 1e-6 &&
              ((points[c] - points[a]).dot(out) + width).abs() < tolerance;
        });
        if (!opposite) continue;
        for (final s in steps) {
          final r = unfoldedRadius(s, width, thick, tolerance * 2);
          if (r != null) {
            face.strip = (angle: bendAngle(s)!, radius: r);
            return;
          }
        }
      }
    });
  }

  bool _continues(_Face a, _Face b) {
    if (a.strip != null || b.strip != null) return false;
    final n = a.normal, m = b.normal;
    if (n != null && m != null) return n.dot(m) > 1 - 1e-7;
    final c = b.cylinder;
    return c != null && _same(a.cylinder, c);
  }

  static List<int> _trace(Map<int, List<int>> next, int start) {
    final loop = <int>[];
    var at = start;
    do {
      loop.add(at);
      final on = next[at];
      if (on == null || on.isEmpty) {
        throw const _Unfit(SheetRecognitionProblem.open);
      }
      at = on.removeLast();
    } while (at != start);
    return loop;
  }

  /// The cylinder all of [face]'s corners are on. The facets needn't run
  /// along it, so its direction can be that of a straight edge, or square to
  /// a round one, instead of what the facets have in common.
  _Cylinder? _cylinder(_Face face, Map<int, List<int>> next) {
    final normals = face.normals;
    CadVec3 longest(CadVec3 a, CadVec3 b) => a.length >= b.length ? a : b;
    CadVec3 step(int a) => points[next[a]!.first] - points[a];
    final turn = normals.map(normals.first.cross).reduce(longest);
    final edges = [for (final a in next.keys) step(a)]
      ..sort((a, b) => b.length.compareTo(a.length));
    final rims = [
      for (final MapEntry(key: a, value: b) in next.entries)
        if (next.containsKey(b.first)) step(a).cross(step(b.first)),
    ];
    final square = rims.isEmpty ? CadVec3.zero : rims.reduce(longest);
    for (final axis in [turn, ...edges.take(12), square]) {
      if (axis.length < 1e-9) continue;
      if (_around(face, axis.normalized()) case final c?) return c;
    }
    return null;
  }

  _Cylinder? _around(_Face face, CadVec3 axis) {
    final normals = face.normals;
    if (normals.any((n) => n.dot(axis).abs() > 0.05)) return null;
    final f = frameAt(CadVec3.zero, axis);
    final all = {for (final t in face.corners) ...t}.map((i) {
      return f.local(points[i]);
    }).toList();
    // The circle through three points as far apart as they come.
    double gap(CadVec3 a, CadVec3 b) =>
        math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));
    final a = all.first;
    final b = all.reduce((p, q) => gap(a, p) >= gap(a, q) ? p : q);
    double least(CadVec3 p) => math.min(gap(a, p), gap(b, p));
    final c = all.reduce((p, q) => least(p) >= least(q) ? p : q);
    final d = 2 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y));
    if (d.abs() < 1e-12) return null;
    double square(CadVec3 p) => p.x * p.x + p.y * p.y;
    final center = CadVec3(
      (square(a) * (b.y - c.y) +
              square(b) * (c.y - a.y) +
              square(c) * (a.y - b.y)) /
          d,
      (square(a) * (c.x - b.x) +
              square(b) * (a.x - c.x) +
              square(c) * (b.x - a.x)) /
          d,
    );
    final radius = gap(center, a);
    if (all.any((p) => (gap(center, p) - radius).abs() > tolerance / 10)) {
      return null;
    }
    final at = f.at(center.x, center.y);
    final out = points[face.corners.first.first] - at;
    return _Cylinder(axis, at, radius, convex: normals.first.dot(out) > 0);
  }

  /// Finds the thickness: the distance between the flat faces with the same
  /// outline on opposite sides of the material that covers most area.
  void _pairFaces() {
    final flat = [
      for (final f in faces)
        if (f.normal != null) f,
    ]..sort((a, b) => b.area.compareTo(a.area));
    final pairs = <(double, _Face, _Face)>[];
    for (final (i, a) in flat.indexed) {
      final n = a.normal!, p = points[a.corners.first.first];
      for (final b in flat.skip(i + 1)) {
        if (b.area < a.area * (1 - 1e-4) - tolerance) break;
        if (n.dot(b.normal!) > -1 + 1e-7) continue;
        final t = n.dot(p - points[b.corners.first.first]);
        if (t <= tolerance || !_mirrored(a, b, t)) continue;
        pairs.add((t, a, b));
      }
    }
    if (pairs.isEmpty) throw const _Unfit(SheetRecognitionProblem.noSheet);
    // Distances to the nearest tolerance, and the area at each.
    final covered = <int, double>{};
    int step(double t) => (t / tolerance).round();
    for (final (t, a, _) in pairs) {
      covered[step(t)] = (covered[step(t)] ?? 0) + a.area;
    }
    final best = pairs.reduce(
      (a, b) => covered[step(a.$1)]! >= covered[step(b.$1)]! ? a : b,
    );
    thickness = _tidy(best.$1);
    for (final (t, a, b) in pairs) {
      if ((t - thickness).abs() > tolerance) continue;
      under[a] = b;
      under[b] = a;
    }
  }

  /// Whether every corner of [a] is [t] straight above one of [b].
  bool _mirrored(_Face a, _Face b, double t) {
    Iterable<int> rim(_Face f) => f.loops.expand((l) => l);
    if (rim(a).length != rim(b).length) return false;
    final down = a.normal! * t;
    final below = [for (final i in rim(b)) points[i]];
    return rim(a).every((i) {
      final p = points[i] - down;
      return below.any((q) => (p - q).length < tolerance);
    });
  }

  /// [loop] cut where the face on the other side changes.
  List<_Side> _sides(_Face face, List<int> loop) {
    final n = loop.length;
    _Face other(int i) => _beyond(loop[i % n], loop[(i + 1) % n]);
    final start = Iterable<int>.generate(n)
        .where((i) => other(i) != other(i + n - 1))
        .firstOrNull;
    if (start == null) {
      return [
        _Side([...loop, loop.first], other(0)),
      ];
    }
    final out = <_Side>[];
    for (var i = start; i < start + n; i++) {
      final f = other(i);
      if (out.isEmpty || out.last.other != f) {
        out.add(_Side([loop[i % n]], f));
      }
      out.last.points.add(loop[(i + 1) % n]);
    }
    return out;
  }

  List<int> _outer(_Face face) =>
      face.loops.reduce((a, b) => _turn(face, a) >= _turn(face, b) ? a : b);

  double _turn(_Face face, List<int> loop) {
    var s = CadVec3.zero;
    final o = points[loop.first];
    for (var i = 1; i + 1 < loop.length; i++) {
      s += (points[loop[i]] - o).cross(points[loop[i + 1]] - o);
    }
    return s.dot(face.normal!);
  }

  /// The surfaces with walls that are cut slanting through the sheet, to
  /// meet all the way at a corner, cut square to it where their short side
  /// ends. Null when there are none.
  List<CadSurface>? squared() {
    _weld();
    _classify();
    _pairFaces();
    final along = <(int, int), List<_Face>>{};
    Iterable<(int, int)> edges(_Face f) => [
      for (final loop in f.loops)
        for (var i = 0; i < loop.length; i++)
          (loop[i], loop[(i + 1) % loop.length]),
    ];
    for (final f in faces) {
      for (final e in edges(f)) {
        (along[e] ??= []).add(f);
      }
    }
    final moved = {for (final f in faces) f: <int, CadVec3>{}};
    for (final cut in faces) {
      final e = cut.normal;
      if (e == null) continue;
      for (final (a, b) in edges(cut)) {
        for (final long in along[(b, a)] ?? const <_Face>[]) {
          final c = long.cylinder;
          if (c == null ? long.normal == null : !c.convex) continue;
          CadVec3 normal(int i) {
            if (c == null) return long.normal!;
            final d = points[i] - c.center;
            return (d - c.axis * d.dot(c.axis)).normalized();
          }

          // Along the bend, or across the edge of a flat face.
          final way =
              c?.axis ?? long.normal!.cross(points[b] - points[a]).normalized();
          final lean = way.dot(e);
          if (lean.abs() < 0.1) continue;
          final sharp = [
            for (final i in [a, b]) normal(i).dot(e),
          ];
          if (sharp.any((d) => d > 1e-6 || d < -0.99) ||
              sharp.every((d) => d > -1e-6)) {
            continue;
          }
          for (final i in [a, b]) {
            final n = normal(i);
            final to = points[i] + way * (thickness * n.dot(e) / lean);
            moved[long]![i] = to;
            moved[cut]![i] = to;
            // The edge of the sheet that ends there.
            for (final (p, q) in edges(long)) {
              if (p != i && q != i || (p, q) == (b, a)) continue;
              for (final g in along[(q, p)] ?? const <_Face>[]) {
                final m = g.normal;
                if (m != null &&
                    m.dot(e).abs() < 1e-6 &&
                    m.dot(n).abs() < 1e-6) {
                  moved[g]![i] = to;
                }
              }
            }
          }
        }
      }
    }
    if (moved.values.every((m) => m.isEmpty)) return null;
    return [
      for (final f in faces)
        CadSurface(
          const CadEntityProps(),
          points: [
            for (final t in f.corners)
              for (final i in t) moved[f]![i] ?? points[i],
          ],
          faces: [
            for (var i = 0; i < f.corners.length; i++)
              [i * 3, i * 3 + 1, i * 3 + 2],
          ],
        ),
    ];
  }

  /// The bends that leave the piece with [face] on top.
  List<_Fold> _folds(_Face face) => [
    for (final s in _sides(face, _outer(face))) ?_fold(face, s),
  ];

  _Fold? _fold(_Face face, _Side side) {
    if (side.other.strip case final strip?) {
      for (final s in _sides(side.other, _outer(side.other))) {
        final far = s.other;
        if (far == face ||
            !under.containsKey(far) ||
            far.normal!.dot(face.normal!) < 0.5) {
          continue;
        }
        return _Fold(side, strip.angle, strip.radius, far, down: false);
      }
      return null;
    }
    final c = side.other.cylinder;
    if (c == null || c.axis.dot(face.normal!).abs() > 1e-5) return null;
    if (_out(c, side).dot(face.normal!) < 1 - 1e-4) return null;
    for (final loop in side.other.loops) {
      for (final s in _sides(side.other, loop)) {
        final far = s.other;
        if (far == face || !under.containsKey(far) || !_alongAxis(c, s)) {
          continue;
        }
        return _Fold(
          side,
          _angle(face.normal!, far.normal!),
          _tidy(c.convex ? c.radius - thickness : c.radius),
          far,
          down: c.convex,
        );
      }
    }
    return null;
  }

  /// Out of the solid from cylinder [c] at [side], which runs along it.
  CadVec3 _out(_Cylinder c, _Side side) {
    final d = points[side.points.first] - c.center;
    final out = (d - c.axis * d.dot(c.axis)).normalized();
    return c.convex ? out : out * -1;
  }

  bool _alongAxis(_Cylinder c, _Side s) {
    final d = points[s.points.last] - points[s.points.first];
    return d.length > tolerance && d.normalized().dot(c.axis).abs() > 1 - 1e-6;
  }

  bool _same(_Cylinder? a, _Cylinder b) =>
      a != null &&
      a.convex == b.convex &&
      (a.radius - b.radius).abs() < tolerance &&
      a.axis.dot(b.axis).abs() > 1 - 1e-6 &&
      (a.center - b.center).length < tolerance;

  static double _angle(CadVec3 a, CadVec3 b) {
    final angle = math.atan2(a.cross(b).length, a.dot(b));
    final degrees = angle * 180 / math.pi;
    return (degrees - degrees.round()).abs() < 1e-4
        ? degrees.round() * math.pi / 180
        : angle;
  }

  /// [v] without the last few digits, when they are only noise.
  static double _tidy(double v) {
    final r = (v * 1000).round() / 1000;
    return (r - v).abs() < 1e-4 ? r : v;
  }

  /// The flat piece with [face] on top, seen in [frame], and everything
  /// beyond it. Its outline starts along [from], where its own bend is.
  ({Loop outline, List<Loop> holes, List<SheetFlange> flanges}) _piece(
    _Face face,
    Frame3 frame,
    _Side? from,
  ) {
    if (!used.add(face) || !used.add(under[face]!)) {
      throw const _Unfit(SheetRecognitionProblem.ring);
    }
    final outer = _outer(face);
    final sides = _sides(face, outer);
    if (from != null) {
      final first = sides.indexWhere(
        (s) => s.points.first == from.points.first,
      );
      sides.addAll(sides.sublist(0, first));
      sides.removeRange(0, first);
    }
    final outline = <CadPolylineVertex>[];
    final flanges = <SheetFlange>[];
    for (final (i, s) in sides.indexed) {
      final edge = outline.length;
      _draw(outline, s, face, frame);
      if (from != null && i == 0) continue;
      if (_fold(face, s) case final fold?) {
        flanges.add(_flange(face, fold, edge));
      }
    }
    volume += (loopArea(outline)) * thickness;
    final holes = <Loop>[];
    for (final loop in face.loops) {
      if (loop == outer) continue;
      final hole = <CadPolylineVertex>[];
      for (final s in _sides(face, loop)) {
        _draw(hole, s, face, frame);
      }
      volume += loopArea(hole) * thickness;
      holes.add(hole);
    }
    return (outline: outline, holes: holes, flanges: flanges);
  }

  /// Of the part, worked out exactly.
  double volume = 0;

  /// Adds [side] to [loop], without its last point.
  void _draw(Loop loop, _Side side, _Face face, Frame3 frame) {
    CadPolylineVertex at(CadVec3 p, [double bulge = 0]) {
      final q = frame.local(p);
      return CadPolylineVertex(_tidy(q.x), _tidy(q.y), bulge: bulge);
    }

    final c = side.other.cylinder;
    if (c == null || c.axis.dot(face.normal!).abs() < 1 - 1e-6) {
      final flat = side.other.normal != null || c != null;
      final all = flat
          ? [side.points.first]
          : side.points.sublist(0, side.points.length - 1);
      loop.addAll([for (final i in all) at(points[i])]);
      return;
    }
    final center = frame.local(c.center);
    double angle(int i) {
      final p = frame.local(points[i]);
      return math.atan2(p.y - center.y, p.x - center.x);
    }

    var sweep = 0.0;
    for (var i = 1; i < side.points.length; i++) {
      final d = angle(side.points[i]) - angle(side.points[i - 1]);
      sweep += d - 2 * math.pi * (d / (2 * math.pi)).roundToDouble();
    }
    // An arc of more than half a turn is drawn as two.
    final parts = sweep.abs() > math.pi + 1e-6 ? 2 : 1;
    final bulge = math.tan(sweep / parts / 4);
    loop.add(at(points[side.points.first], bulge));
    if (parts == 1) return;
    final a = angle(side.points.first) + sweep / 2;
    loop.add(
      CadPolylineVertex(
        _tidy(center.x + c.radius * math.cos(a)),
        _tidy(center.y + c.radius * math.sin(a)),
        bulge: bulge,
      ),
    );
  }

  SheetFlange _flange(_Face face, _Fold fold, int edge) {
    final a = points[fold.side.points.first], b = points[fold.side.points.last];
    final flat = fold.side.other.strip != null;
    final x = (a - b).normalized(), normal = fold.far.normal!;
    final width = (a - b).length;
    // The side of the far piece that its bend is on.
    final near = _sides(fold.far, _outer(fold.far)).where((s) {
      final d = points[s.points.last] - points[s.points.first];
      return d.length > tolerance &&
          d.normalized().dot(x) > 1 - 1e-6 &&
          (flat
              ? s.other == fold.side.other
              : _same(s.other.cylinder, fold.side.other.cylinder!));
    }).firstOrNull;
    if (near == null) throw const _Unfit(SheetRecognitionProblem.otherShape);
    final p = points[near.points.first];
    final frame = Frame3(
      p + x * (b - p).dot(x) - normal * thickness,
      x,
      normal.cross(x),
      normal,
    );
    final piece = _piece(fold.far, frame, near);
    final start = flat ? null : _end(fold, b + x * width, x);
    final end = flat ? null : _end(fold, b, x * -1);
    double past(BendEnd? e) => e?.at(1, fold.angle, fold.radius) ?? 0;
    // How much longer the bend is on average.
    double extra(BendEnd? e) => e == null
        ? 0
        : e.overhang +
              e.flare / 2 +
              e.miter * fold.radius * (1 - math.cos(fold.angle)) / fold.angle;
    final outer = fold.radius + thickness;
    volume += flat
        ? fold.side.other.area * thickness
        : (width + extra(start) + extra(end)) *
              fold.angle *
              (outer * outer - fold.radius * fold.radius) /
              2;
    bendTops.add(fold.side.other);
    radii[fold.radius] = (radii[fold.radius] ?? 0) + width;
    final o = piece.outline;
    final height = o.length < 3 ? 0.0 : o[2].y;
    final plain =
        o.length == 4 &&
        o.every((v) => v.bulge == 0) &&
        (o[0].x + past(end)).abs() < 1e-3 &&
        (o[1].x - width - past(start)).abs() < 1e-3 &&
        (o[3].y - height).abs() < 1e-3;
    final setback =
        outer * (fold.angle < math.pi / 2 ? math.tan(fold.angle / 2) : 1);
    final top = o.fold(0.0, (y, v) => math.max(y, v.y));
    return SheetFlange(
      edge: edge,
      length: plain && !flat ? _tidy(height + setback) : top,
      measure: plain && !flat ? FlangeLength.outside : FlangeLength.tangent,
      angle: fold.angle,
      radius: fold.radius,
      down: fold.down,
      unbent: flat,
      relief: BendRelief.none,
      startMiter: plain ? math.atan2(o[1].x - o[2].x, height) : 0,
      endMiter: plain ? math.atan2(o[3].x - o[0].x, height) : 0,
      bendStart: start,
      bendEnd: end,
      outline: plain ? null : o,
      holes: piece.holes,
      flanges: piece.flanges,
    );
  }

  /// The end of [fold] at the [corner] of the piece it leaves, where [out]
  /// points on past it. Null when it is square.
  BendEnd? _end(_Fold fold, CadVec3 corner, CadVec3 out) {
    final bend = fold.side.other, c = bend.cylinder!;
    final zero = _out(c, fold.side);
    final rim = [for (final loop in bend.loops) ...loop];
    final reach = [for (final i in rim) (points[i] - corner).dot(out)];
    // The other end's points are further from here than from there.
    final half = reach.reduce(math.min) / 2;
    final at = <(double, double)>[];
    for (final (k, i) in rim.indexed) {
      if (reach[k] < half) continue;
      final from = points[i] - c.center;
      final away =
          (from - c.axis * from.dot(c.axis)).normalized() * (c.convex ? 1 : -1);
      at.add((_angle(zero, away) / fold.angle, reach[k]));
    }
    final overhang = at.fold(
      0.0,
      (m, p) => p.$1 < 1e-4 ? math.max(m, p.$2) : m,
    );
    // Which of the two ways of widening fits the points better.
    (double, double) fit(double Function(double turn) shape) {
      var weight = 0.0, sum = 0.0;
      for (final (turn, d) in at) {
        if (turn < 1e-4) continue;
        weight += shape(turn) * shape(turn);
        sum += shape(turn) * (d - overhang);
      }
      final k = weight == 0 ? 0.0 : sum / weight;
      return (
        _tidy(k),
        at.fold(0.0, (m, p) {
          if (p.$1 < 1e-4) return m;
          return math.max(m, (overhang + k * shape(p.$1) - p.$2).abs());
        }),
      );
    }

    final (flare, off) = fit((turn) => turn);
    final (miter, miss) = fit(
      (turn) => fold.radius * math.sin(fold.angle * turn),
    );
    final end = off <= miss
        ? BendEnd(overhang: _tidy(overhang), flare: flare)
        : BendEnd(overhang: _tidy(overhang), miter: miter);
    return end.overhang == 0 && end.flare == 0 && end.miter == 0 ? null : end;
  }

  /// The volume between a facet of a cylinder round Z and the cylinder, and
  /// the greatest distance between them.
  static (double, double) _under(
    CadVec3 p,
    CadVec3 q,
    CadVec3 r,
    double radius,
  ) {
    final n = (q - p).cross(r - p);
    final area = n.length / 2;
    final apart = n.normalized().dot(CadVec3(p.x, p.y)).abs();
    const steps = 4;
    var sum = 0.0, nearest = radius;
    void at(double u, double v) {
      final m = p * (1 - u - v) + q * u + r * v;
      final square = m.x * m.x + m.y * m.y;
      sum += (radius * radius - square) / square;
      nearest = math.min(nearest, math.sqrt(square));
    }

    // Three points in each of the smaller triangles that [steps] cuts make.
    for (var i = 0; i < steps; i++) {
      for (var j = 0; i + j < steps; j++) {
        for (final (u, v) in const [(1, 1), (4, 1), (1, 4)]) {
          at((i + u / 6) / steps, (j + v / 6) / steps);
          if (i + j < steps - 1) {
            at((i + 1 - u / 6) / steps, (j + 1 - v / 6) / steps);
          }
        }
      }
    }
    final mean = sum / (steps * steps * 3);
    return (mean * area * apart / 2, radius - nearest);
  }

  /// Checks that [found] is the solid, after [find].
  void compare(SheetRecognition found) {
    final part = found.part!, frame = found.frame!;
    const unlike = _Unfit(SheetRecognitionProblem.otherShape);
    if (!_allUsed()) throw unlike;
    // What the facets leave out of round faces, or add in hollow ones.
    var solid = mesh.volume.abs(), sag = 0.0;
    for (final f in faces) {
      final c = f.cylinder;
      if (c == null) continue;
      final side = frameAt(c.center, c.axis);
      for (final t in f.corners) {
        final [p, q, r] = [for (final i in t) side.local(points[i])];
        final (gap, deep) = _under(p, q, r, c.radius);
        solid += gap * (c.convex ? 1 : -1);
        sag = math.max(sag, deep);
      }
    }
    if ((solid - volume).abs() > solid * 1e-3) throw unlike;
    final folded = part.mesh(tolerance: tolerance);
    final own = [for (final p in folded.points) frame.movePoint(p)];
    final near = _Nearness(own, folded.triangles);
    if (!points.every((p) => near.within(p, tolerance * 2))) throw unlike;
    // The cut end of a bend is as coarse as its two faces together.
    final back = _Nearness(points, mesh.triangles);
    if (!own.every((p) => back.within(p, sag * 1.5 + tolerance * 2))) {
      throw unlike;
    }
  }

  /// Whether every face is a side of a piece or a bend, or goes straight
  /// through the sheet from one side to the other.
  bool _allUsed() {
    final bends = {
      for (final top in bendTops)
        for (final f in faces)
          if (f == top ||
              (top.strip == null
                  ? _behind(top.cylinder!, f.cylinder)
                  : f == under[top]))
            f,
    };
    // More than two faces meet along an edge where two walls just touch, so
    // [across] doesn't have them all.
    final along = <(int, int), List<_Face>>{};
    for (final f in faces) {
      for (final loop in f.loops) {
        for (var i = 0; i < loop.length; i++) {
          final a = loop[i], b = loop[(i + 1) % loop.length];
          (along[a < b ? (a, b) : (b, a)] ??= []).add(f);
        }
      }
    }
    final beside = {for (final f in faces) f: <_Face>{}};
    for (final all in along.values) {
      for (final f in all) {
        beside[f]!.addAll(all);
      }
    }
    return faces.every((f) {
      if (used.contains(f)) return true;
      if (bends.contains(f)) return f.loops.length == 1;
      final next = beside[f]!;
      if (next.any(bends.contains)) return true;
      return next.any(
        (g) =>
            used.contains(g) &&
            next.contains(under[g]) &&
            f.normals.every((n) => n.dot(g.normal!).abs() < 0.01),
      );
    });
  }

  /// Whether [other] is the far side of the sheet from [c], round a bend.
  bool _behind(_Cylinder c, _Cylinder? other) =>
      other != null &&
      other.convex != c.convex &&
      ((other.radius - c.radius).abs() - thickness).abs() < tolerance &&
      other.axis.dot(c.axis).abs() > 1 - 1e-6 &&
      (other.center - c.center).length < tolerance;
}

/// Finds whether points are near a mesh, by a tree of boxes round its
/// triangles.
class _Nearness {
  _Nearness(List<CadVec3> points, this.triangles)
    : _at = Float64List(points.length * 3) {
    for (final (i, p) in points.indexed) {
      _at[i * 3] = p.x;
      _at[i * 3 + 1] = p.y;
      _at[i * 3 + 2] = p.z;
    }
    final count = triangles.length ~/ 3;
    _order = List.generate(count, (i) => i);
    if (count > 0) _split(0, count);
  }

  /// The coordinates of the points, one after another.
  final Float64List _at;
  final List<int> triangles;
  late final List<int> _order;

  /// For each node: its box, the range of triangles in it, and the number of
  /// its second half (the first half follows it), or 0 for none.
  final _boxes = <double>[];
  final _from = <int>[], _to = <int>[], _second = <int>[];

  /// The triangle that the last point was near. The next is often near it
  /// too.
  int _last = 0;

  int _split(int from, int to) {
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (var k = from; k < to; k++) {
      for (var i = 0; i < 3; i++) {
        final p = triangles[_order[k] * 3 + i] * 3;
        for (var d = 0; d < 3; d++) {
          final v = _at[p + d];
          if (v < lo[d]) lo[d] = v;
          if (v > hi[d]) hi[d] = v;
        }
      }
    }
    final node = _from.length;
    _boxes
      ..addAll(lo)
      ..addAll(hi);
    _from.add(from);
    _to.add(to);
    _second.add(0);
    if (to - from <= 4) return node;
    var d = 0;
    for (var i = 1; i < 3; i++) {
      if (hi[i] - lo[i] > hi[d] - lo[d]) d = i;
    }
    double key(int t) =>
        _at[triangles[t * 3] * 3 + d] +
        _at[triangles[t * 3 + 1] * 3 + d] +
        _at[triangles[t * 3 + 2] * 3 + d];
    final part = _order.sublist(from, to)
      ..sort((a, b) => key(a).compareTo(key(b)));
    _order.setRange(from, to, part);
    final middle = (from + to) ~/ 2;
    _split(from, middle);
    _second[node] = _split(middle, to);
    return node;
  }

  bool within(CadVec3 p, double distance) {
    if (_order.isEmpty) return false;
    final square = distance * distance;
    return _near(_last, p.x, p.y, p.z, square) ||
        _within(0, p.x, p.y, p.z, square);
  }

  bool _within(int node, double x, double y, double z, double square) {
    final b = node * 6;
    double past(double v, double lo, double hi) => v < lo
        ? lo - v
        : v > hi
        ? v - hi
        : 0;
    final dx = past(x, _boxes[b], _boxes[b + 3]);
    final dy = past(y, _boxes[b + 1], _boxes[b + 4]);
    final dz = past(z, _boxes[b + 2], _boxes[b + 5]);
    if (dx * dx + dy * dy + dz * dz > square) return false;
    if (_second[node] != 0) {
      return _within(node + 1, x, y, z, square) ||
          _within(_second[node], x, y, z, square);
    }
    for (var k = _from[node]; k < _to[node]; k++) {
      if (_near(_order[k], x, y, z, square)) {
        _last = _order[k];
        return true;
      }
    }
    return false;
  }

  /// Whether triangle [t] comes nearer to a point than the root of [square].
  bool _near(int t, double x, double y, double z, double square) {
    final a = triangles[t * 3] * 3;
    final b = triangles[t * 3 + 1] * 3;
    final c = triangles[t * 3 + 2] * 3;
    final ax = _at[a], ay = _at[a + 1], az = _at[a + 2];
    final ux = _at[b] - ax, uy = _at[b + 1] - ay, uz = _at[b + 2] - az;
    final vx = _at[c] - ax, vy = _at[c + 1] - ay, vz = _at[c + 2] - az;
    final px = x - ax, py = y - ay, pz = z - az;
    final nx = uy * vz - uz * vy;
    final ny = uz * vx - ux * vz;
    final nz = ux * vy - uy * vx;
    final size = nx * nx + ny * ny + nz * nz;
    final off = px * nx + py * ny + pz * nz;
    if (off * off > square * size) return false;
    if (size > 0) {
      // How far along both sides from the first corner it is, times [size].
      final v =
          (uy * pz - uz * py) * nx +
          (uz * px - ux * pz) * ny +
          (ux * py - uy * px) * nz;
      final u =
          (py * vz - pz * vy) * nx +
          (pz * vx - px * vz) * ny +
          (px * vy - py * vx) * nz;
      if (u >= 0 && v >= 0 && u + v <= size) return true;
    }
    return _nearEdge(a, b, x, y, z, square) ||
        _nearEdge(b, c, x, y, z, square) ||
        _nearEdge(c, a, x, y, z, square);
  }

  bool _nearEdge(int a, int b, double x, double y, double z, double square) {
    final dx = _at[b] - _at[a];
    final dy = _at[b + 1] - _at[a + 1];
    final dz = _at[b + 2] - _at[a + 2];
    final px = x - _at[a], py = y - _at[a + 1], pz = z - _at[a + 2];
    final long = dx * dx + dy * dy + dz * dz;
    var t = long == 0 ? 0.0 : (px * dx + py * dy + pz * dz) / long;
    t = t < 0
        ? 0
        : t > 1
        ? 1
        : t;
    final ex = px - dx * t, ey = py - dy * t, ez = pz - dz * t;
    return ex * ex + ey * ey + ez * ez <= square;
  }
}
