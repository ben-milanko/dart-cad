import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:cad_trace/cad_trace.dart';

/// The lines, arcs and circles a scan was cut in, in the plane of the cut,
/// [scale] times as large.
List<CadEntity> sliceShapes(
  ScanSlice slice,
  CadEntityProps props, {
  double scale = 1,
  double elevation = 0,
  CadVec3 normal = CadVec3.unitZ,
}) {
  final out = <CadEntity>[];
  void add(
    List<CadPolylineVertex> vertices,
    bool closed,
    ({Pt center, double radius})? circle,
  ) => out.add(
    circle != null
        ? CadCircle(
            props,
            center: CadVec3(
              circle.center.x * scale,
              circle.center.y * scale,
              elevation,
            ),
            radius: circle.radius * scale,
            normal: normal,
          )
        : CadPolyline(
            props,
            vertices: [
              for (final v in vertices)
                CadPolylineVertex(v.x * scale, v.y * scale, bulge: v.bulge),
            ],
            closed: closed,
            elevation: elevation,
            normal: normal,
          ),
  );

  // One surface at a time, so that two sides of thin sheet stay apart.
  for (final part in _nested(slice.loops)) {
    final (even, noise) = _even(part.first);
    final fitted = fitOutlines(
      [for (final l in part) l == part.first ? even : _even(l).$1],
      OutlineFitOptions(
        tolerance: math.max(noise * 4, _size(part.first) * 2e-4),
        blur: _step(part.first),
      ),
    );
    for (final o in fitted.outlines) {
      final c = o.circle;
      add(
        [
          for (final v in o.vertices)
            () {
              final p = fitted.back(v.x, v.y);
              return CadPolylineVertex(p.x, p.y, bulge: v.bulge);
            }(),
        ],
        true,
        c == null
            ? null
            : (center: fitted.back(c.center.x, c.center.y), radius: c.radius),
      );
    }
  }
  for (final points in [
    for (final r in slice.runs) _even(r, closed: false).$1,
    slice.points,
  ]) {
    for (final r in fitRuns(points)) {
      add(r.vertices, r.closed, r.circle);
    }
  }
  return out;
}

double _size(List<Pt> of) {
  var x0 = double.infinity, y0 = double.infinity;
  var x1 = double.negativeInfinity, y1 = double.negativeInfinity;
  for (final p in of) {
    x0 = math.min(x0, p.x);
    y0 = math.min(y0, p.y);
    x1 = math.max(x1, p.x);
    y1 = math.max(y1, p.y);
  }
  return math.max(x1 - x0, y1 - y0);
}

double _apart(Pt a, Pt b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

double _around(List<Pt> of, {bool closed = true}) {
  var sum = 0.0;
  for (var i = closed ? 0 : 1; i < of.length; i++) {
    sum += _apart(of[i], of[(i - 1) % of.length]);
  }
  return sum;
}

/// How far apart its points are.
double _step(List<Pt> of) => _around(of) / of.length;

/// [of] with its points the same distance apart, so that small triangles
/// count for no more than large ones, and how rough it is.
(List<Pt>, double) _even(List<Pt> of, {bool closed = true}) {
  final length = _around(of, closed: closed);
  final n = math.min(4000, math.max(400, of.length));
  final step = length / n;
  final out = <Pt>[of.first];
  var due = step;
  for (var i = 1; i < of.length + (closed ? 1 : 0); i++) {
    final a = of[i - 1], b = of[i % of.length];
    final l = _apart(a, b);
    while (due <= l && out.length < n) {
      final t = due / l;
      out.add((x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t));
      due += step;
    }
    due -= l;
  }
  // How far points are off the line between those a few on either side.
  final off = <double>[];
  final k = math.max(2, (of.length / 200).ceil());
  for (var i = k; i + k < of.length; i++) {
    final a = of[i - k], b = of[i + k], p = of[i];
    final l = _apart(a, b);
    if (l == 0) continue;
    off.add(((b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)).abs() / l);
  }
  off.sort();
  return (out, off.isEmpty ? 0 : off[off.length ~/ 2] * 1.4826);
}

double _area(List<Pt> of) {
  var sum = 0.0;
  for (var i = 0; i < of.length; i++) {
    final a = of[i], b = of[(i + 1) % of.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum / 2;
}

bool _inside(Pt p, List<Pt> loop) {
  var odd = false;
  for (var i = 0, j = loop.length - 1; i < loop.length; j = i++) {
    final a = loop[i], b = loop[j];
    if (a.y > p.y != b.y > p.y &&
        p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      odd = !odd;
    }
  }
  return odd;
}

/// Each outside, running counter-clockwise, with the holes in it, running
/// clockwise. Specks are left out.
List<List<List<Pt>>> _nested(List<List<Pt>> loops) {
  if (loops.isEmpty) return const [];
  final all = [for (final l in loops) (l, _area(l))]
    ..sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
  // Where the plane grazes a rough surface there are many slivers.
  final size = _size(all.first.$1);
  final rough = _even(all.first.$1).$2;
  all.removeWhere((l) {
    final wide = 2 * l.$2.abs() / _around(l.$1);
    return _size(l.$1) < size * 0.005 ||
        wide < math.max(4 * rough, size * 3e-4);
  });
  final depth = <int>[];
  final of = <int>[];
  final out = <List<List<Pt>>>[];
  for (final (i, (loop, area)) in all.indexed) {
    var parent = -1;
    for (var j = i - 1; j >= 0 && parent < 0; j--) {
      if (_inside(loop.first, all[j].$1)) parent = j;
    }
    depth.add(parent < 0 ? 0 : depth[parent] + 1);
    final hole = depth[i].isOdd;
    final run = area < 0 == hole ? loop : loop.reversed.toList();
    if (hole) {
      of.add(of[parent]);
      out[of[parent]].add(run);
    } else {
      of.add(out.length);
      out.add([run]);
    }
  }
  return out;
}
