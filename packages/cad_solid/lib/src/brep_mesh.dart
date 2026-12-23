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
    final builder = MeshBuilder(weld: 1e-6 * (1 + _size));
    // Corners that the file gives twice become one, so that faces that meet
    // are known to.
    var last = -1;
    final kept = <int>[];
    for (var i = 0; i < _owners.length; i++) {
      if (_owners[i] != last) {
        builder.nextFace();
        last = _owners[i];
        kept.add(last);
      }
      final [a, b, c] = _triangles.sublist(i * 3, i * 3 + 3);
      builder.triangle(
        _points[a],
        _points[mirrored ? c : b],
        _points[mirrored ? b : c],
      );
    }
    final m = builder.build();
    final points = scale == 1 && place == null
        ? m.points
        : [for (final p in m.points) (place?.call(p) ?? p) * scale];
    final sizes = List.filled(kept.length, 0);
    for (final f in m.faces) {
      sizes[f]++;
    }
    return (
      faces: meshFaces(
        TriMesh(points, m.triangles, m.faces, smoothFaces: true),
        const CadEntityProps(),
        colorOf: (face) => _colors[kept[face]],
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
    void run(double a, double b) {
      if (b - a <= 1e-9 * (b - a + a.abs())) return;
      final e = SolidEdge(c, a, b, SolidVertex(c.at(a)), SolidVertex(c.at(b)));
      for (final t in edgeStops(e, tolerance: _tolerance, angle: _angle)) {
        out.add(c.at(t));
      }
    }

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
