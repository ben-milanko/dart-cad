import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// How far the points of a scan are from a part.
class ScanDeviation {
  ScanDeviation(this.distances, this.limit) {
    final near = <double>[];
    // Enough to say how they are spread.
    final step = math.max(1, distances.length ~/ 200000);
    var beyond = 0, all = 0;
    for (var i = 0; i < distances.length; i += step) {
      final d = distances[i].abs();
      all++;
      if (d <= limit) {
        near.add(d);
      } else {
        beyond++;
      }
    }
    near.sort();
    _near = near;
    this.beyond = all == 0 ? 0 : beyond / all;
  }

  /// For each point, positive outside of the part. Those further away than
  /// [limit] are infinite.
  final Float32List distances;
  final double limit;

  late final List<double> _near;

  /// The share of points further away than [limit], such as those of the
  /// table the part was on.
  late final double beyond;

  /// How near the nearest [share] of the points within [limit] are.
  double within(double share) => _near.isEmpty
      ? double.infinity
      : _near[math.min(_near.length - 1, (share * _near.length).floor())];
}

/// How far each of [points] is from the surface made of triangles with
/// corners [corners], nine numbers each, that run counter-clockwise seen
/// from outside. Anything further than [limit] counts as infinitely far.
ScanDeviation deviationOf(
  Float32List points,
  Float64List corners, {
  required double limit,
}) => ScanDeviation(TriangleGrid(corners, limit).distances(points), limit);

/// Triangles by where they are, to find the nearest.
class TriangleGrid {
  TriangleGrid(this.t, this.limit) {
    final n = t.length ~/ 9;
    var low = const CadVec3(double.infinity, double.infinity, double.infinity);
    var high = low * -1;
    for (var i = 0; i < t.length; i += 3) {
      low = CadVec3(
        math.min(low.x, t[i]),
        math.min(low.y, t[i + 1]),
        math.min(low.z, t[i + 2]),
      );
      high = CadVec3(
        math.max(high.x, t[i]),
        math.max(high.y, t[i + 1]),
        math.max(high.z, t[i + 2]),
      );
    }
    if (n == 0) low = high = CadVec3.zero;
    _low = low - CadVec3(limit, limit, limit);
    final d = high - low + CadVec3(limit, limit, limit) * 2;
    final longest = math.max(d.x, math.max(d.y, d.z));
    _size = math.max(longest / 96, 1e-12);
    _nx = (d.x / _size).ceil().clamp(1, 97);
    _ny = (d.y / _size).ceil().clamp(1, 97);
    _nz = (d.z / _size).ceil().clamp(1, 97);
    _cells = List.filled(_nx * _ny * _nz, null);
    for (var i = 0; i < n; i++) {
      final o = i * 9;
      double least(int k) =>
          math.min(t[o + k], math.min(t[o + k + 3], t[o + k + 6])) - limit;
      double most(int k) =>
          math.max(t[o + k], math.max(t[o + k + 3], t[o + k + 6])) + limit;
      final a = CadVec3(t[o], t[o + 1], t[o + 2]);
      final u = CadVec3(t[o + 3], t[o + 4], t[o + 5]) - a;
      final v = CadVec3(t[o + 6], t[o + 7], t[o + 8]) - a;
      final m = u.cross(v);
      if (m.length == 0) continue;
      final w = m.normalized();
      final half = _size / 2 * (w.x.abs() + w.y.abs() + w.z.abs()) + limit;
      for (
        var x = _at(least(0), _low.x, _nx);
        x <= _at(most(0), _low.x, _nx);
        x++
      ) {
        for (
          var y = _at(least(1), _low.y, _ny);
          y <= _at(most(1), _low.y, _ny);
          y++
        ) {
          for (
            var z = _at(least(2), _low.z, _nz);
            z <= _at(most(2), _low.z, _nz);
            z++
          ) {
            final c = _low + CadVec3(x + 0.5, y + 0.5, z + 0.5) * _size;
            if ((c - a).dot(w).abs() > half) continue;
            (_cells[(z * _ny + y) * _nx + x] ??= []).add(i);
          }
        }
      }
    }
  }

  final Float64List t;
  final double limit;
  late final CadVec3 _low;
  late final double _size;
  late final int _nx, _ny, _nz;
  late final List<List<int>?> _cells;

  int _at(double v, double low, int n) =>
      ((v - low) / _size).floor().clamp(0, n - 1);

  Float32List distances(Float32List p) {
    final out = Float32List(p.length ~/ 3);
    for (var i = 0; i < out.length; i++) {
      final hit = nearest(CadVec3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
      out[i] = hit?.distance ?? double.infinity;
    }
    return out;
  }

  /// The nearest point of the surface to [q], which way the surface faces
  /// there and how far [q] is outside of it. Null when it is too far away.
  ({CadVec3 point, CadVec3 normal, double distance})? nearest(CadVec3 q) {
    final d = q - _low;
    final x = (d.x / _size).floor(), y = (d.y / _size).floor();
    final z = (d.z / _size).floor();
    if (x < 0 || y < 0 || z < 0 || x >= _nx || y >= _ny || z >= _nz) {
      return null;
    }
    final cell = _cells[(z * _ny + y) * _nx + x];
    if (cell == null) return null;
    var best = limit * limit, face = 0.0;
    CadVec3? point, normal;
    for (final i in cell) {
      final o = i * 9;
      final a = CadVec3(t[o], t[o + 1], t[o + 2]);
      final b = CadVec3(t[o + 3], t[o + 4], t[o + 5]);
      final c = CadVec3(t[o + 6], t[o + 7], t[o + 8]);
      final on = _nearestOf(q, a, b, c);
      final off = q - on;
      final far = off.dot(off);
      if (far > best * (1 + 1e-9) + 1e-18) continue;
      final n = (b - a).cross(c - a).normalized();
      // At an edge that two share, the one that is seen more from the front
      // says which side it is on.
      final facing = off.dot(n).abs();
      if (point != null && far > best * (1 - 1e-9) && facing <= face) continue;
      (best, face, point, normal) = (far, facing, on, n);
    }
    if (point == null) return null;
    final side = (q - point).dot(normal!) < 0 ? -1 : 1;
    return (point: point, normal: normal, distance: math.sqrt(best) * side);
  }
}

CadVec3 _nearestOf(CadVec3 p, CadVec3 a, CadVec3 b, CadVec3 c) {
  final ab = b - a, ac = c - a, ap = p - a;
  final d1 = ab.dot(ap), d2 = ac.dot(ap);
  if (d1 <= 0 && d2 <= 0) return a;
  final bp = p - b;
  final d3 = ab.dot(bp), d4 = ac.dot(bp);
  if (d3 >= 0 && d4 <= d3) return b;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) return a + ab * (d1 / (d1 - d3));
  final cp = p - c;
  final d5 = ab.dot(cp), d6 = ac.dot(cp);
  if (d6 >= 0 && d5 <= d6) return c;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) return a + ac * (d2 / (d2 - d6));
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) {
    return b + (c - b) * ((d4 - d3) / (d4 - d3 + d5 - d6));
  }
  final k = 1 / (va + vb + vc);
  return a + ab * (vb * k) + ac * (vc * k);
}
