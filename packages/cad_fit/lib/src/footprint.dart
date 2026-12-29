import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_trace/cad_trace.dart' show Pt;

/// The outlines of the area that scattered points cover.
class Footprint {
  /// Of [points], x and y in turn. Empty places that a circle of radius
  /// [reach] doesn't fit in count as covered.
  Footprint(Float64List points, this.reach) {
    var x0 = double.infinity, y0 = x0, x1 = -x0, y1 = -x0;
    for (var i = 0; i < points.length; i += 2) {
      x0 = math.min(x0, points[i]);
      x1 = math.max(x1, points[i]);
      y0 = math.min(y0, points[i + 1]);
      y1 = math.max(y1, points[i + 1]);
    }
    final long = math.max(x1 - x0, y1 - y0) + reach * 4;
    cell = math.max(reach / 5, long / 1500);
    _x = x0 - reach * 2;
    _y = y0 - reach * 2;
    _w = ((x1 - x0 + reach * 4) / cell).ceil() + 1;
    _h = ((y1 - y0 + reach * 4) / cell).ceil() + 1;
    const far = 1e12;
    // Each grid point keeps how far the point nearest to it is, not just
    // which cell that is in, or the outline would be a cell out.
    final near = Float64List(_w * _h)..fillRange(0, _w * _h, far);
    final invCell = 1.0 / cell;
    for (var i = 0; i < points.length; i += 2) {
      final px = (points[i] - _x) * invCell;
      final py = (points[i + 1] - _y) * invCell;
      final cx = px.round();
      final cy = py.round();
      for (var y = cy - 1; y <= cy + 1; y++) {
        final dy = py - y;
        final dy2 = dy * dy;
        final row = y * _w;
        for (var x = cx - 1; x <= cx + 1; x++) {
          final dx = px - x;
          final d2 = dx * dx + dy2;
          final k = row + x;
          if (d2 < near[k]) near[k] = d2;
        }
      }
    }
    final most = math.max(_w, _h);
    final line = Float64List(most), d = Float64List(most);
    final v = Int32List(most), z = Float64List(most + 1);
    _spread(near, line, d, v, z);
    final r = reach / cell;
    final out = near;
    for (var k = 0; k < out.length; k++) {
      final dist = math.sqrt(out[k]) - r;
      // Just inside, how far it is to the outside is known better than a
      // cell.
      out[k] = dist >= 0
          ? 0
          : dist > -1.5
          ? dist * dist
          : far;
    }
    _spread(out, line, d, v, z);
    _in = out;
    for (var k = 0; k < out.length; k++) {
      _in[k] = math.sqrt(out[k]) - r;
    }
  }

  final double reach;
  late final double cell, _x, _y;
  late final int _w, _h;

  /// How far inside each grid point is, in cells.
  late final Float64List _in;

  /// The diameter of the largest circle that fits in it.
  double get widest => _in.fold(0.0, math.max) * cell * 2;

  double get area {
    var n = 0;
    for (final d in _in) {
      if (d > 0) n++;
    }
    return n * cell * cell;
  }

  bool covers(double x, double y, [double slack = 0]) {
    final cx = ((x - _x) / cell).round(), cy = ((y - _y) / cell).round();
    if (cx < 0 || cy < 0 || cx >= _w || cy >= _h) return false;
    return _in[cy * _w + cx] * cell > -slack;
  }

  /// To each, the least of the squared distance to any other plus what that
  /// one has.
  void _spread(
    Float64List f,
    Float64List line,
    Float64List d,
    Int32List v,
    Float64List z,
  ) {
    final w = _w, h = _h;
    void run(int n) {
      var k = 0;
      v[0] = 0;
      z[0] = double.negativeInfinity;
      z[1] = double.infinity;
      for (var q = 1; q < n; q++) {
        final lq = line[q] + q * q;
        var p = v[k];
        var s = (lq - line[p] - p * p) / (2.0 * (q - p));
        while (s <= z[k]) {
          k--;
          p = v[k];
          s = (lq - line[p] - p * p) / (2.0 * (q - p));
        }
        k++;
        v[k] = q;
        z[k] = s;
        z[k + 1] = double.infinity;
      }
      k = 0;
      for (var q = 0; q < n; q++) {
        while (z[k + 1] < q) {
          k++;
        }
        final vk = v[k];
        final p = q - vk;
        d[q] = p * p + line[vk];
      }
    }

    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        line[x] = f[row + x];
      }
      run(w);
      for (var x = 0; x < w; x++) {
        f[row + x] = d[x];
      }
    }
    for (var x = 0; x < w; x++) {
      for (var y = 0, idx = x; y < h; y++, idx += w) {
        line[y] = f[idx];
      }
      run(h);
      for (var y = 0, idx = x; y < h; y++, idx += w) {
        f[idx] = d[y];
      }
    }
  }

  /// Closed runs with the covered side on their left: outsides
  /// counter-clockwise, holes clockwise.
  List<List<Pt>> loops() {
    // The crossing on each grid edge: across ones first, then up ones.
    final next = <int, int>{};
    final n = _w * _h;
    double at(int x, int y) => _in[y * _w + x];
    for (var y = 0; y + 1 < _h; y++) {
      for (var x = 0; x + 1 < _w; x++) {
        final a = at(x, y) > 0, b = at(x + 1, y) > 0;
        final c = at(x + 1, y + 1) > 0, d = at(x, y + 1) > 0;
        if (a == b && b == c && c == d) continue;
        final k = y * _w + x;
        // Bottom, right, top, left.
        final e = [k, n + k + 1, k + _w, n + k];
        final inside = [a, b, c, d];
        // Going round, the covered part is entered at one edge and left at
        // the next: the outline runs from where it is left to where it was
        // entered.
        final enter = <int>[], leave = <int>[];
        for (var i = 0; i < 4; i++) {
          final now = inside[i], then = inside[(i + 1) % 4];
          if (!now && then) enter.add(i);
          if (now && !then) leave.add(i);
        }
        if (enter.length == 1) {
          next[e[leave.first]] = e[enter.first];
          continue;
        }
        final joined =
            at(x, y) + at(x + 1, y) + at(x + 1, y + 1) + at(x, y + 1) > 0;
        for (final i in leave) {
          next[e[i]] = e[joined ? (i + 1) % 4 : (i + 3) % 4];
        }
      }
    }
    Pt point(int e) {
      final up = e >= n;
      final k = up ? e - n : e;
      final x = k % _w, y = k ~/ _w;
      final p = _in[k], q = _in[up ? k + _w : k + 1];
      final t = p / (p - q);
      return (
        x: _x + (x + (up ? 0 : t)) * cell,
        y: _y + (y + (up ? t : 0)) * cell,
      );
    }

    final out = <List<Pt>>[];
    while (next.isNotEmpty) {
      final start = next.keys.first;
      final loop = <Pt>[];
      int? e = start;
      while (e != null) {
        loop.add(point(e));
        e = next.remove(e);
        if (e == start) break;
      }
      if (loop.length > 7) out.add(loop);
    }
    return out;
  }
}

/// The area of [loop], negative when it runs clockwise.
double areaOf(List<Pt> loop) {
  var sum = 0.0;
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum / 2;
}
