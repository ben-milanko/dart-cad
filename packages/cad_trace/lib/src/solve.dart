import 'dart:math' as math;
import 'dart:typed_data';

/// A point on the sheet, millimetres, or in a picture, pixels.
typedef Pt = ({double x, double y});

double distance(Pt a, Pt b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

/// Solves [a] x = [b], or returns null when there is no one answer. Both are
/// used up.
List<double>? solveLinear(List<Float64List> a, Float64List b) {
  final n = b.length;
  for (var c = 0; c < n; c++) {
    var best = c;
    for (var r = c + 1; r < n; r++) {
      if (a[r][c].abs() > a[best][c].abs()) best = r;
    }
    if (a[best][c].abs() < 1e-14) return null;
    final row = a[best];
    a[best] = a[c];
    a[c] = row;
    final v = b[best];
    b[best] = b[c];
    b[c] = v;
    for (var r = c + 1; r < n; r++) {
      final f = a[r][c] / row[c];
      if (f == 0) continue;
      for (var k = c; k < n; k++) {
        a[r][k] -= f * row[k];
      }
      b[r] -= f * v;
    }
  }
  final x = List<double>.filled(n, 0);
  for (var r = n - 1; r >= 0; r--) {
    var s = b[r];
    for (var k = r + 1; k < n; k++) {
      s -= a[r][k] * x[k];
    }
    x[r] = s / a[r][r];
  }
  return x;
}

/// Changes [start] until the squares of what [errors] gives add up to as
/// little as possible.
List<double> leastSquares(
  List<double> start,
  List<double> Function(List<double>) errors, {
  required List<double> steps,
  int rounds = 40,
}) {
  var x = start;
  var e = errors(x);
  double total(List<double> e) => e.fold(0, (s, v) => s + v * v);
  var cost = total(e);
  var damping = 1e-3;
  final n = x.length;
  for (var round = 0; round < rounds; round++) {
    final slopes = [
      for (var k = 0; k < n; k++)
        () {
          final up = errors([...x]..[k] += steps[k]);
          final down = errors([...x]..[k] -= steps[k]);
          return [
            for (var i = 0; i < e.length; i++)
              (up[i] - down[i]) / (2 * steps[k]),
          ];
        }(),
    ];
    final a = [for (var k = 0; k < n; k++) Float64List(n)];
    final b = Float64List(n);
    for (var j = 0; j < n; j++) {
      for (var k = 0; k <= j; k++) {
        var s = 0.0;
        for (var i = 0; i < e.length; i++) {
          s += slopes[j][i] * slopes[k][i];
        }
        a[j][k] = a[k][j] = s;
      }
      for (var i = 0; i < e.length; i++) {
        b[j] -= slopes[j][i] * e[i];
      }
    }
    var better = false;
    while (!better && damping < 1e12) {
      final step = solveLinear([
        for (var k = 0; k < n; k++)
          Float64List.fromList(a[k])..[k] += damping * a[k][k] + 1e-12,
      ], Float64List.fromList(b));
      if (step != null) {
        final next = [for (var k = 0; k < n; k++) x[k] + step[k]];
        final ne = errors(next);
        final c = total(ne);
        if (c < cost) {
          final gained = cost - c;
          (x, e, better) = (next, ne, true);
          cost = c;
          damping = math.max(damping / 10, 1e-9);
          if (gained < cost * 1e-9) return x;
          break;
        }
      }
      damping *= 10;
    }
    if (!better) break;
  }
  return x;
}

/// Takes flat points to flat points as a camera does: nine numbers, row by
/// row, the last 1. Null when [from] and [to] don't settle it.
List<double>? perspective(List<Pt> from, List<Pt> to) {
  final a = [for (var i = 0; i < 8; i++) Float64List(8)];
  final b = Float64List(8);
  // Of a size near 1, or the sums lose their small parts.
  var size = 1e-9, sizeTo = 1e-9;
  for (var i = 0; i < from.length; i++) {
    size = [size, from[i].x.abs(), from[i].y.abs()].reduce(math.max);
    sizeTo = [sizeTo, to[i].x.abs(), to[i].y.abs()].reduce(math.max);
  }
  void add(List<double> row, double v) {
    for (var j = 0; j < 8; j++) {
      for (var k = 0; k < 8; k++) {
        a[j][k] += row[j] * row[k];
      }
      b[j] += row[j] * v;
    }
  }

  for (var i = 0; i < from.length; i++) {
    final x = from[i].x / size, y = from[i].y / size;
    final u = to[i].x / sizeTo, v = to[i].y / sizeTo;
    add([x, y, 1, 0, 0, 0, -u * x, -u * y], u);
    add([0, 0, 0, x, y, 1, -v * x, -v * y], v);
  }
  final h = solveLinear(a, b);
  if (h == null) return null;
  return [
    h[0] * sizeTo / size,
    h[1] * sizeTo / size,
    h[2] * sizeTo,
    h[3] * sizeTo / size,
    h[4] * sizeTo / size,
    h[5] * sizeTo,
    h[6] / size,
    h[7] / size,
    1,
  ];
}

Pt throughPerspective(List<double> h, double x, double y) {
  final w = h[6] * x + h[7] * y + h[8];
  return (
    x: (h[0] * x + h[1] * y + h[2]) / w,
    y: (h[3] * x + h[4] * y + h[5]) / w,
  );
}

/// The line that fits points best: a point on it and its direction.
({Pt on, double dx, double dy}) fitLine(Iterable<Pt> points) {
  var n = 0, sx = 0.0, sy = 0.0;
  for (final p in points) {
    n++;
    sx += p.x;
    sy += p.y;
  }
  final mx = sx / n, my = sy / n;
  var xx = 0.0, xy = 0.0, yy = 0.0;
  for (final p in points) {
    final x = p.x - mx, y = p.y - my;
    xx += x * x;
    xy += x * y;
    yy += y * y;
  }
  final angle = math.atan2(2 * xy, xx - yy) / 2;
  return (on: (x: mx, y: my), dx: math.cos(angle), dy: math.sin(angle));
}
