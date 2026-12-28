import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'mesh.dart';
import 'part_source.dart';
import 'solid.dart';
import 'solid_mesh.dart';
import 'step_face.dart';
import 'step_surface.dart';

/// Triangles, and how many each face of the solid has of them.
typedef MeshedFaces = ({List<CadFace> faces, List<int> sizes});

/// An edge between two corners of a [BrepMesher]. Without a curve it is
/// straight. [forward] is whether it runs the way its curve does.
typedef MeshedEdge = ({int start, int end, Curve3? curve, bool forward});

/// Makes the triangles of one solid that another program's file describes by
/// its faces, edges and corners, joined where they meet.
///
/// All of it is in millimetres.
class BrepMesher {
  /// For a solid that is about [size] across.
  BrepMesher(double size)
    : _size = size,
      _tolerance = math.max(0.02, size / 4000);

  final double _size, _tolerance;
  static const _angle = math.pi / 18;

  final _points = <CadVec3>[];
  final _corners = <Object, int>{};
  final _edges = <Object, List<int>>{};

  late final _filler = StepFaceMesher(
    _points,
    tolerance: _tolerance,
    angle: _angle,
  );
  final _triangles = <int>[], _owners = <int>[];
  final _colors = <CadColor>[];

  int add(CadVec3 p) {
    _points.add(p);
    return _points.length - 1;
  }

  /// The corner that the file knows as [key].
  int corner(Object key, CadVec3 Function() at) => _corners[key] ??= add(at());

  /// The points along the edge that the file knows as [key], both ends
  /// included.
  List<int> edge(Object key, MeshedEdge Function() read) => _edges[key] ??= () {
    final (start: a, end: b, :curve, :forward) = read();
    if (curve == null) return [a, b];
    final out = [a];
    for (final p in _between(
      curve,
      _points[a],
      _points[b],
      closed: a == b,
      forward: forward,
    )) {
      // A curve can start over right where the edge begins or ends.
      if ((p - _points[out.last]).length > 1e-3 * _tolerance &&
          (p - _points[b]).length > 1e-3 * _tolerance) {
        out.add(add(p));
      }
    }
    return out..add(b);
  }();

  /// Like [edge], for one whose points between its ends are known.
  List<int> line(Object key, (int, List<CadVec3>, int) Function() read) =>
      _edges[key] ??= () {
        final (a, middle, b) = read();
        return [a, for (final p in middle) add(p), b];
      }();

  /// Points between the parameters [from] and [to] of [c], which straight
  /// lines through them follow closely enough.
  List<CadVec3> between(Curve3 c, double from, double to) {
    if (to - from <= 1e-9 * (to - from + from.abs())) return const [];
    final e = SolidEdge(
      c,
      from,
      to,
      SolidVertex(c.at(from)),
      SolidVertex(c.at(to)),
    );
    return [
      for (final t in edgeStops(e, tolerance: _tolerance, angle: _angle))
        c.at(t),
    ];
  }

  /// How far apart ends can be that are meant to meet, for [sewn].
  double gap = 0;

  final _ends = <(int, int, int), List<int>>{};
  final _seams = <(int, int), List<List<int>>>{};

  /// The corner within [gap] of [p].
  int _end(CadVec3 p) {
    final wide = 4 * gap;
    int cell(double v) => (v / wide).floor();
    for (final x in {cell(p.x - gap), cell(p.x + gap)}) {
      for (final y in {cell(p.y - gap), cell(p.y + gap)}) {
        for (final z in {cell(p.z - gap), cell(p.z + gap)}) {
          for (final i in _ends[(x, y, z)] ?? const <int>[]) {
            if ((_points[i] - p).length <= gap) return i;
          }
        }
      }
    }
    final i = add(p);
    (_ends[(cell(p.x), cell(p.y), cell(p.z))] ??= []).add(i);
    return i;
  }

  /// The point that is part [at] of the way along the points [line].
  CadVec3 _along(List<int> line, double at) {
    var length = 0.0;
    for (var i = 1; i < line.length; i++) {
      length += (_points[line[i]] - _points[line[i - 1]]).length;
    }
    var left = at * length, i = 1;
    double step() => (_points[line[i]] - _points[line[i - 1]]).length;
    while (i < line.length - 1 && left > step()) {
      left -= step();
      i++;
    }
    final a = _points[line[i - 1]], b = _points[line[i]];
    return a + (b - a) * (left / math.max(step(), 1e-300));
  }

  /// The points along an edge through [line], for a file whose faces don't
  /// say where they meet: those of an edge that was there before, if this is
  /// the same one.
  List<int> sewn(List<CadVec3> line) {
    final a = _end(line.first), b = _end(line.last);
    final own = [
      a,
      for (final p in line.skip(1).take(line.length - 2)) add(p),
      b,
    ];
    // Lines that follow one curve in other steps differ as much as that.
    final near = 3 * _tolerance + gap;
    bool same(List<int> other) => [
      0.25,
      0.5,
      0.75,
    ].every((t) => (_along(own, t) - _along(other, t)).length <= near);
    final all = _seams[a < b ? (a, b) : (b, a)] ??= [];
    for (final other in all) {
      for (final way in [other, other.reversed.toList()]) {
        if (way.first == a && way.last == b && same(way)) return way;
      }
    }
    all.add(own);
    return own;
  }

  /// Adds the face of [surface] on the left of [loops], seen from outside.
  /// [same] is whether the surface's normal points there, and [out] whether
  /// the face is used that way round. False when it can't be filled.
  bool face(
    StepSurface surface,
    List<List<int>> loops, {
    required bool same,
    required CadColor color,
    bool out = true,
    bool doubtful = false,
  }) {
    final List<int>? made;
    try {
      made = _filler.fill(surface, [
        for (final l in loops) same ? l : l.reversed.toList(),
      ], doubtful: doubtful);
    } on Error {
      // Numbers that no surface can have.
      return false;
    }
    if (made == null) return false;
    for (var i = 0; i < made.length; i += 3) {
      final (a, b, c) = (made[i], made[i + 1], made[i + 2]);
      _triangles.addAll(same == out ? [a, b, c] : [a, c, b]);
      _owners.add(_colors.length);
    }
    _colors.add(color);
    return true;
  }

  /// The faces that were added, as many times larger as [scale]. [place] moves
  /// them first, and with [mirrored] turns them inside out.
  MeshedFaces finish({
    double scale = 1,
    CadVec3 Function(CadVec3 p)? place,
    bool mirrored = false,
  }) {
    final (m, colors) = _build(mirrored: mirrored);
    final points = scale == 1 && place == null
        ? m.points
        : [for (final p in m.points) (place?.call(p) ?? p) * scale];
    return _faces(points, m.triangles, m.faces, colors);
  }

  /// Like [finish], for a file that doesn't say which faces are of one solid,
  /// nor which side of them is outside: each closed skin becomes a solid,
  /// with those inside it. When some are open, all of it is one.
  List<MeshedFaces> finishLoose({double scale = 1}) {
    final (m, colors) = _build();
    final triangles = [...m.triangles];
    final n = m.points.length;
    // The triangles at each edge, and whether they go from its lower point.
    final edges = <int, List<(int, bool)>>{};
    Iterable<(int, bool)> sides(int t) sync* {
      for (var k = 0; k < 3; k++) {
        final a = triangles[t * 3 + k], b = triangles[t * 3 + (k + 1) % 3];
        yield a < b ? (a * n + b, true) : (b * n + a, false);
      }
    }

    for (var t = 0; t < m.faces.length; t++) {
      for (final (e, up) in sides(t)) {
        (edges[e] ??= []).add((t, up));
      }
    }
    final skins = <List<int>>[];
    final skinOf = List.filled(m.faces.length, -1);
    final turned = List.filled(m.faces.length, false);
    for (var first = 0; first < m.faces.length; first++) {
      if (skinOf[first] >= 0) continue;
      final skin = [first];
      skinOf[first] = skins.length;
      for (var i = 0; i < skin.length; i++) {
        final t = skin[i];
        for (final (e, up) in sides(t)) {
          final both = edges[e]!;
          if (both.length != 2) continue;
          final (other, way) = both.first.$1 == t ? both.last : both.first;
          if (skinOf[other] >= 0) continue;
          skinOf[other] = skins.length;
          // They should go opposite ways along what they share.
          turned[other] = turned[t] == (up != way);
          skin.add(other);
        }
      }
      skins.add(skin);
    }
    void turn(List<int> skin) {
      for (final t in skin) {
        turned[t] = !turned[t];
      }
    }

    double volume(List<int> skin) {
      var v = 0.0;
      for (final t in skin) {
        final [a, b, c] = [
          for (var k = 0; k < 3; k++) m.points[triangles[t * 3 + k]],
        ];
        v += a.dot(b.cross(c)) * (turned[t] ? -1 : 1);
      }
      return v;
    }

    final closed = skins.every(
      (s) => s.every((t) => sides(t).every((e) => edges[e.$1]!.length == 2)),
    );
    final groups = <List<int>>[];
    if (closed) {
      for (final s in skins) {
        if (volume(s) < 0) turn(s);
      }
      // One inside another is a hollow in it, and one inside that is not.
      CadVec3 first(List<int> skin) => m.points[triangles[skin.first * 3]];
      final boxes = [for (final s in skins) _boxOf(s, m)];
      final around = [
        for (final s in skins)
          [
            for (final (i, o) in skins.indexed)
              if (!identical(o, s) &&
                  boxes[i].contains(first(s)) &&
                  _isInside(first(s), o, m))
                i,
          ],
      ];
      final groupOf = <int, List<int>>{};
      for (final (i, s) in skins.indexed) {
        if (around[i].length.isEven) groups.add(groupOf[i] = [...s]);
      }
      for (final (i, s) in skins.indexed) {
        if (around[i].length.isEven) continue;
        final into = around[i]
            .where((o) => around[o].length == around[i].length - 1)
            .firstOrNull;
        // Two in the same place can each seem to be in the other.
        if (into != null) turn(s);
        (groupOf[into] ?? (groups..add([])).last).addAll(s);
      }
    } else {
      // As most of them were.
      for (final s in skins) {
        if (s.where((t) => turned[t]).length > s.length / 2) turn(s);
      }
      groups.add([for (final s in skins) ...s]);
    }
    final points = scale == 1
        ? m.points
        : [for (final p in m.points) p * scale];
    return [
      for (final g in groups)
        () {
          final own = <int>[], faces = <int>[], kept = <int, int>{};
          for (final t in g..sort()) {
            final [a, b, c] = triangles.sublist(t * 3, t * 3 + 3);
            own.addAll(turned[t] ? [a, c, b] : [a, b, c]);
            faces.add(kept[m.faces[t]] ??= kept.length);
          }
          return _faces(points, own, faces, [
            for (final f in kept.keys) colors[f],
          ]);
        }(),
    ];
  }

  static Box3 _boxOf(List<int> skin, TriMesh m) {
    final box = Box3();
    for (final t in skin) {
      final (a, b, c) = m.triangle(t);
      box
        ..add(a)
        ..add(b)
        ..add(c);
    }
    return box;
  }

  /// Whether [p] is inside the triangles [skin] of [m].
  static bool _isInside(CadVec3 p, List<int> skin, TriMesh m) {
    // Along a direction that nothing in a drawing has.
    final d = const CadVec3(0.5377, 0.2919, 0.7911).normalized();
    var inside = false;
    for (final t in skin) {
      final (i, j, k) = m.triangle(t);
      final u = j - i, v = k - i, h = d.cross(v), det = u.dot(h);
      if (det.abs() < 1e-18) continue;
      final s = p - i, x = s.dot(h) / det;
      if (x < 0 || x > 1) continue;
      final q = s.cross(u), y = d.dot(q) / det;
      if (y < 0 || x + y > 1 || v.dot(q) / det <= 0) continue;
      inside = !inside;
    }
    return inside;
  }

  /// All triangles, and the colour of each face that has any.
  (TriMesh, List<CadColor>) _build({bool mirrored = false}) {
    final builder = MeshBuilder(weld: 1e-6 * (1 + _size));
    // Corners that the file gives twice become one, so that faces that meet
    // are known to.
    var last = -1;
    final colors = <CadColor>[];
    for (var i = 0; i < _owners.length; i++) {
      if (_owners[i] != last) {
        builder.nextFace();
        last = _owners[i];
        colors.add(_colors[last]);
      }
      final [a, b, c] = _triangles.sublist(i * 3, i * 3 + 3);
      builder.triangle(
        _points[a],
        _points[mirrored ? c : b],
        _points[mirrored ? b : c],
      );
    }
    return (builder.build(), colors);
  }

  static MeshedFaces _faces(
    List<CadVec3> points,
    List<int> triangles,
    List<int> faces,
    List<CadColor> colors,
  ) {
    final sizes = List.filled(colors.length, 0);
    for (final f in faces) {
      sizes[f]++;
    }
    return (
      faces: meshFaces(
        TriMesh(points, triangles, faces, smoothFaces: true),
        const CadEntityProps(),
        colorOf: (face) => colors[face],
      ),
      sizes: sizes,
    );
  }

  /// Points along [c] from [p] to [q], without those.
  List<CadVec3> _between(
    Curve3 c,
    CadVec3 p,
    CadVec3 q, {
    required bool closed,
    required bool forward,
  }) {
    if (c is LineCurve) return const [];
    var period = c.period;
    BSpline? spline;
    if (c is SplineCurve) {
      spline = c.spline;
      if ((spline.start - spline.end).length <= 1e-7 * spline.length) {
        period = spline.to - spline.from;
      }
    }
    // Always along the curve; the other way is turned round at the end.
    final from = c.nearest(forward ? p : q);
    var to = closed ? from : c.nearest(forward ? q : p);
    if (period != null) {
      if (spline != null && to == spline.from) to = spline.to;
      final near = 1e-9 * period;
      to -= period * ((to - from) / period).floorToDouble();
      if (to <= from + near) to += period;
    } else if (to < from) {
      return _between(c, p, q, closed: closed, forward: !forward);
    }
    if (!(to > from)) return const [];
    final out = <CadVec3>[];
    void run(double a, double b) => out.addAll(between(c, a, b));

    if (spline != null && period != null && to > spline.to + 1e-9 * period) {
      run(from, spline.to);
      out.add(spline.end);
      run(spline.from, to - period);
    } else {
      run(from, to);
    }
    return forward ? out : out.reversed.toList();
  }
}
