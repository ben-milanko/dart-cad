import 'dart:math' as math;
import 'dart:typed_data';

import 'scene.dart';

/// Triangles that fill the area [item] of [scene]: X, Y and Z of three
/// corners each, in the scene's coordinates.
///
/// As when it is drawn row by row, a place is inside when a line from there
/// crosses the rings an odd number of times. Rings can run either way round,
/// lie in one another and cross themselves.
Float64List areaTriangles(CadScene scene, CadSceneItem item) {
  final c = scene.corners, rings = scene.rings;
  final (r0, r1) = item.rings;
  // Its plane, from the biggest triangle that a side makes with the first
  // corner of its ring. What all sides turn together would come to nothing
  // where a ring crosses itself.
  var n = const [0.0, 0.0, 0.0], most = 0.0;
  for (var r = r0; r < r1; r++) {
    final from = rings[r * 2] * 3, to = rings[r * 2 + 1] * 3;
    for (var i = from + 3; i + 3 < to; i += 3) {
      double a(int k) => c[i + k % 3] - c[from + k % 3];
      double b(int k) => c[i + 3 + k % 3] - c[from + k % 3];
      final own = [
        for (var k = 0; k < 3; k++) a(k + 1) * b(k + 2) - a(k + 2) * b(k + 1),
      ];
      final size = own[0] * own[0] + own[1] * own[1] + own[2] * own[2];
      if (size > most) {
        most = size;
        n = own;
      }
    }
  }
  // Seen along the axis it faces most.
  var flat = 0;
  for (var k = 1; k < 3; k++) {
    if (n[k].abs() > n[flat].abs()) flat = k;
  }
  if (most == 0) return Float64List(0);
  final across = (flat + 1) % 3, down = (flat + 2) % 3;

  // The sides from top to bottom.
  final sides = <_Side>[];
  final rows = <double>[];
  for (var r = r0; r < r1; r++) {
    final from = rings[r * 2] * 3, to = rings[r * 2 + 1] * 3;
    for (var i = from, j = to - 3; i < to; j = i, i += 3) {
      final a = c[i + down], b = c[j + down];
      rows.add(a);
      if (a < b) sides.add(_Side(c[i + across], a, c[j + across], b));
      if (a > b) sides.add(_Side(c[j + across], b, c[i + across], a));
    }
  }
  sides.sort((a, b) => a.top.compareTo(b.top));
  rows.sort();

  final out = <double>[];
  final at = rings[r0 * 2] * 3;
  final du = -n[across] / n[flat], dv = -n[down] / n[flat];
  void corner(double u, double v) {
    final p = [0.0, 0.0, 0.0];
    p[across] = u;
    p[down] = v;
    p[flat] =
        c[at + flat] + (u - c[at + across]) * du + (v - c[at + down]) * dv;
    out.addAll(p);
  }

  /// What is inside between a side and its [_Side.mate], for as many rows as
  /// they were next to each other.
  void fill(_Side a) {
    final b = a.mate;
    if (b == null) return;
    a.mate = null;
    final y0 = a.since, y1 = a.until;
    final a0 = a.at(y0), a1 = a.at(y1), b0 = b.at(y0), b1 = b.at(y1);
    if (b0 > a0) {
      corner(a0, y0);
      corner(b0, y0);
      corner(b1, y1);
    }
    if (b1 > a1) {
      corner(a0, y0);
      corner(b1, y1);
      corner(a1, y1);
    }
  }

  /// What is inside from the row [y0] to [y1], that all of [here] cross.
  void band(double y0, double y1, List<_Side> here, int splits) {
    for (final s in here) {
      s
        ..x0 = s.at(y0)
        ..x1 = s.at(y1);
    }
    here.sort((a, b) {
      final by = a.x0.compareTo(b.x0);
      return by != 0 ? by : a.x1.compareTo(b.x1);
    });
    // Where two cross on the way it takes two bands.
    if (splits > 0) {
      var first = 1.0;
      for (var i = 0; i + 1 < here.length; i++) {
        final a = here[i], b = here[i + 1];
        if (a.x1 <= b.x1) continue;
        final gap = b.x0 - a.x0;
        first = math.min(first, gap / (gap + a.x1 - b.x1));
      }
      final y = y0 + (y1 - y0) * first;
      if (y > y0 && y < y1) {
        band(y0, y, here, splits - 1);
        band(y, y1, here, splits - 1);
        return;
      }
    }
    for (var i = 0; i + 1 < here.length; i += 2) {
      final a = here[i], b = here[i + 1];
      if (a.mate != b || a.until != y0) {
        fill(a);
        a
          ..mate = b
          ..since = y0;
      }
      a.until = y1;
    }
  }

  var next = 0;
  var here = <_Side>[];
  for (var r = 0; r + 1 < rows.length; r++) {
    final y0 = rows[r], y1 = rows[r + 1];
    if (y0 == y1) continue;
    here.removeWhere((s) => s.bottom <= y0);
    while (next < sides.length && sides[next].top <= y0) {
      here.add(sides[next++]);
    }
    band(y0, y1, here, 16);
  }
  sides.forEach(fill);
  return Float64List.fromList(out);
}

/// A side of a ring, and where it crosses the top and bottom of a band.
class _Side {
  _Side(this.x, this.top, this.end, this.bottom);

  final double x, top, end, bottom;
  double x0 = 0, x1 = 0;

  /// The next one, and from which row to which.
  _Side? mate;
  double since = 0, until = 0;

  double at(double y) => y == bottom
      ? end
      : y == top
      ? x
      : x + (end - x) * (y - top) / (bottom - top);
}
