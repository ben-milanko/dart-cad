import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry.dart';

/// Some of the points of a [CadScan] that are near each other, and the
/// triangles that start at them.
class CadScanCell {
  CadScanCell._(this.start, this.end, this.firstTriangle, this.lastTriangle);

  /// Which points, up to but not including [end]. They are in no order, so
  /// that any first part of them is a thinner version of all.
  final int start, end;

  /// Which triangles, up to but not including [lastTriangle].
  final int firstTriangle, lastTriangle;

  double _minX = double.infinity, _maxX = double.negativeInfinity;
  double _minY = double.infinity, _maxY = double.negativeInfinity;
  double _minZ = double.infinity, _maxZ = double.negativeInfinity;

  /// The box around its points and triangles, relative to
  /// [CadScan.origin].
  CadVec3 get low => CadVec3(_minX, _minY, _minZ);
  CadVec3 get high => CadVec3(_maxX, _maxY, _maxZ);

  void _growOver(Float32List points, Int32List? triangles) {
    var minX = _minX, maxX = _maxX;
    var minY = _minY, maxY = _maxY;
    var minZ = _minZ, maxZ = _maxZ;
    for (var at = start * 3, endAt = end * 3; at < endAt; at += 3) {
      final x = points[at], y = points[at + 1], z = points[at + 2];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      if (z < minZ) minZ = z;
      if (z > maxZ) maxZ = z;
    }
    if (triangles != null) {
      for (var i = firstTriangle * 3, last = lastTriangle * 3; i < last; i++) {
        final at = triangles[i] * 3;
        final x = points[at], y = points[at + 1], z = points[at + 2];
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        if (z < minZ) minZ = z;
        if (z > maxZ) maxZ = z;
      }
    }
    _minX = minX;
    _maxX = maxX;
    _minY = minY;
    _maxY = maxY;
    _minZ = minZ;
    _maxZ = maxZ;
  }
}

/// What a 3D scanner or a phone saw: points, or a surface of triangles.
/// There can be millions, so these are flat arrays, and they are sorted into
/// [cells] for a view to skip what it can't show.
class CadScan {
  CadScan._(
    this.origin,
    this.points,
    this.colors,
    this.triangles,
    this.cells,
    this.thinnedBy,
  );

  /// Sorts what a reader found. Takes [points] as x, y, z relative to
  /// [origin], [colors] as 0xRRGGBB for each, and [triangles] as three
  /// points each. Points that aren't numbers are left out, and so are
  /// triangles of points that don't exist.
  factory CadScan({
    CadVec3 origin = CadVec3.zero,
    required Float32List points,
    Uint32List? colors,
    Int32List? triangles,
    int thinnedBy = 1,
  }) => _sorted(origin, points, colors, triangles, thinnedBy);

  /// What [points] are relative to, so that they stay exact far from zero.
  final CadVec3 origin;

  /// x, y, z of every point.
  final Float32List points;

  /// 0xRRGGBB of every point; null when the scan has no colours.
  final Uint32List? colors;

  /// Shown in place of [colors] for now, as while it is compared with a
  /// part. Not kept.
  Uint32List? shades;

  /// Three indexes into [points] for each triangle; null for a scan of
  /// points alone.
  final Int32List? triangles;

  final List<CadScanCell> cells;

  /// One in how many of the file's points these are: more than 1 when it had
  /// more than could be held.
  final int thinnedBy;

  int get pointCount => points.length ~/ 3;
  int get triangleCount => (triangles?.length ?? 0) ~/ 3;
  bool get isEmpty => points.isEmpty;

  /// Opposite corners of the box around it, relative to [origin]; both zero
  /// when empty.
  late final (CadVec3, CadVec3) box = () {
    if (cells.isEmpty) return (CadVec3.zero, CadVec3.zero);
    var lo = cells.first.low, hi = cells.first.high;
    for (final c in cells) {
      lo = CadVec3(
        math.min(lo.x, c._minX),
        math.min(lo.y, c._minY),
        math.min(lo.z, c._minZ),
      );
      hi = CadVec3(
        math.max(hi.x, c._maxX),
        math.max(hi.y, c._maxY),
        math.max(hi.z, c._maxZ),
      );
    }
    return (lo, hi);
  }();

  /// About how far apart neighbouring points are.
  late final double spacing = () {
    // As flat pieces: a cell of points on a surface has two sides that
    // count.
    var area = 0.0;
    for (final c in cells) {
      final d = c.high - c.low;
      final a = d.x * d.y, b = d.y * d.z, e = d.z * d.x;
      area += math.max(a, math.max(b, e));
    }
    return pointCount == 0 ? 0.0 : math.sqrt(area / pointCount);
  }();

  /// x, y, z of which way the surface faces at every point, for a scan with
  /// [triangles]; zeros at points without any. Which side is the outside is
  /// as in the file.
  late final Float32List normals = () {
    final p = points, out = Float32List(p.length);
    final t = triangles ?? Int32List(0);
    for (var i = 0; i < t.length; i += 3) {
      final a = t[i] * 3, b = t[i + 1] * 3, c = t[i + 2] * 3;
      final ax = p[a], ay = p[a + 1], az = p[a + 2];
      final ux = p[b] - ax, uy = p[b + 1] - ay, uz = p[b + 2] - az;
      final vx = p[c] - ax, vy = p[c + 1] - ay, vz = p[c + 2] - az;
      // As long as the triangle is large, so that slivers don't count.
      final x = uy * vz - uz * vy;
      final y = uz * vx - ux * vz;
      final z = ux * vy - uy * vx;
      out[a] += x;
      out[a + 1] += y;
      out[a + 2] += z;
      out[b] += x;
      out[b + 1] += y;
      out[b + 2] += z;
      out[c] += x;
      out[c + 1] += y;
      out[c + 2] += z;
    }
    for (var i = 0; i < out.length; i += 3) {
      final x = out[i], y = out[i + 1], z = out[i + 2];
      final l = math.sqrt(x * x + y * y + z * z);
      if (l == 0) continue;
      final inv = 1.0 / l;
      out[i] = x * inv;
      out[i + 1] = y * inv;
      out[i + 2] = z * inv;
    }
    return out;
  }();

  /// Point [i], in the coordinates of the scan.
  CadVec3 point(int i) =>
      origin + CadVec3(points[i * 3], points[i * 3 + 1], points[i * 3 + 2]);

  /// This with everything [scale] times as large. With [yUp], what is up in
  /// it along Y, as in the files of phone apps, is so along Z.
  CadScan scaled(double scale, {bool yUp = false}) {
    if (scale == 1 && !yUp) return this;
    final p = points, out = Float32List(p.length);
    for (var i = 0; i < p.length; i += 3) {
      final y = p[i + 1] * scale, z = p[i + 2] * scale;
      out[i] = p[i] * scale;
      out[i + 1] = yUp ? -z : y;
      out[i + 2] = yUp ? y : z;
    }
    final o = origin * scale;
    final now = [
      for (final c in cells)
        CadScanCell._(c.start, c.end, c.firstTriangle, c.lastTriangle),
    ];
    for (final c in now) {
      c._growOver(out, triangles);
    }
    return CadScan._(
      yUp ? CadVec3(o.x, -o.z, o.y) : o,
      out,
      colors,
      triangles,
      now,
      thinnedBy,
    );
  }

  static CadScan _sorted(
    CadVec3 origin,
    Float32List from,
    Uint32List? colors,
    Int32List? triangles,
    int thinnedBy,
  ) {
    final n = from.length ~/ 3;
    final grid = _Grid.around(from, n);
    final count = grid.count;

    // How many points come before those of each cell, then their order.
    final cellOf = Int32List(n);
    final starts = Int32List(count + 1);
    final gx = grid.x, gy = grid.y, gz = grid.z;
    final invSize = 1.0 / grid.size;
    final nx = grid.nx, ny = grid.ny;
    final nx1 = nx - 1, ny1 = ny - 1, nz1 = grid.nz - 1;
    for (var i = 0, pAt = 0; i < n; i++, pAt += 3) {
      final px = from[pAt], py = from[pAt + 1], pz = from[pAt + 2];
      if (!(px + py + pz).isFinite) {
        cellOf[i] = -1;
        continue;
      }
      final vx = (px - gx) * invSize;
      final vy = (py - gy) * invSize;
      final vz = (pz - gz) * invSize;
      final ix = vx <= 0 ? 0 : (vx >= nx1 ? nx1 : vx.toInt());
      final iy = vy <= 0 ? 0 : (vy >= ny1 ? ny1 : vy.toInt());
      final iz = vz <= 0 ? 0 : (vz >= nz1 ? nz1 : vz.toInt());
      final c = (iz * ny + iy) * nx + ix;
      cellOf[i] = c;
      starts[c + 1]++;
    }
    for (var c = 0; c < count; c++) {
      starts[c + 1] += starts[c];
    }
    final kept = starts[count];
    final order = Int32List(kept);
    final next = Int32List.fromList(starts);
    for (var i = 0; i < n; i++) {
      final c = cellOf[i];
      if (c >= 0) order[next[c]++] = i;
    }
    // The same every time, so that a scan always looks the same.
    var seed = 12345;
    for (var c = 0; c < count; c++) {
      final start = starts[c];
      for (var i = starts[c + 1] - 1; i > start; i--) {
        // Small enough for a double to hold the product, as on the web.
        seed = (seed * 16807) % 2147483647;
        final j = start + seed % (i - start + 1);
        final other = order[i];
        order[i] = order[j];
        order[j] = other;
      }
    }

    final points = Float32List(kept * 3);
    final own = colors == null || colors.length < n ? null : Uint32List(kept);
    if (own != null) {
      final srcColors = colors!;
      for (var k = 0, dst = 0; k < kept; k++, dst += 3) {
        final i = order[k];
        final src = i * 3;
        points[dst] = from[src];
        points[dst + 1] = from[src + 1];
        points[dst + 2] = from[src + 2];
        own[k] = srcColors[i];
      }
    } else {
      for (var k = 0, dst = 0; k < kept; k++, dst += 3) {
        final src = order[k] * 3;
        points[dst] = from[src];
        points[dst + 1] = from[src + 1];
        points[dst + 2] = from[src + 2];
      }
    }

    // Triangles go with their first point.
    Int32List? faces;
    final faceStarts = Int32List(count + 1);
    if (triangles != null) {
      final now = Int32List(n)..fillRange(0, n, -1);
      for (var k = 0; k < kept; k++) {
        now[order[k]] = k;
      }
      final last = triangles.length - triangles.length % 3;
      for (var t = 0; t < last; t += 3) {
        final a = triangles[t];
        if (a < 0 || a >= n || now[a] < 0) continue;
        final b = triangles[t + 1];
        if (b < 0 || b >= n || now[b] < 0) continue;
        final c = triangles[t + 2];
        if (c < 0 || c >= n || now[c] < 0) continue;
        faceStarts[cellOf[a] + 1]++;
      }
      for (var c = 0; c < count; c++) {
        faceStarts[c + 1] += faceStarts[c];
      }
      final sorted = faces = Int32List(faceStarts[count] * 3);
      final nextFace = Int32List.fromList(faceStarts);
      for (var t = 0; t < last; t += 3) {
        final a = triangles[t];
        if (a < 0 || a >= n) continue;
        final na = now[a];
        if (na < 0) continue;
        final b = triangles[t + 1];
        if (b < 0 || b >= n) continue;
        final nb = now[b];
        if (nb < 0) continue;
        final c = triangles[t + 2];
        if (c < 0 || c >= n) continue;
        final nc = now[c];
        if (nc < 0) continue;
        final at = nextFace[cellOf[a]]++ * 3;
        sorted[at] = na;
        sorted[at + 1] = nb;
        sorted[at + 2] = nc;
      }
    }

    final cells = <CadScanCell>[];
    for (var c = 0; c < count; c++) {
      if (starts[c] == starts[c + 1]) continue;
      final cell = CadScanCell._(
        starts[c],
        starts[c + 1],
        faceStarts[c],
        faceStarts[c + 1],
      );
      cells.add(cell.._growOver(points, faces));
    }
    return CadScan._(origin, points, own, faces, cells, thinnedBy);
  }
}

/// Cubes that the points of a scan are sorted into.
class _Grid {
  _Grid(this.x, this.y, this.z, this.size, this.nx, this.ny, this.nz);

  factory _Grid.around(Float32List p, int n) {
    // From a sample, without its strays: one point a mile off must not leave
    // all the others in one cell.
    final step = math.max(1, n ~/ 5000);
    (double, double) range(int axis) {
      final all = <double>[
        for (var i = 0; i < n; i += step)
          if (p[i * 3 + axis].isFinite) p[i * 3 + axis],
      ]..sort();
      if (all.isEmpty) return (0, 0);
      final skip = all.length ~/ 100;
      return (all[skip], all[all.length - 1 - skip]);
    }

    final (x0, x1) = range(0);
    final (y0, y1) = range(1);
    final (z0, z1) = range(2);
    final longest = math.max(x1 - x0, math.max(y1 - y0, z1 - z0));
    // Scans are of surfaces, so the cells in use go up with the square.
    final across = math.min(48, math.max(1, math.sqrt(n / 3000).ceil()));
    final size = longest > 0 ? longest / across : 1.0;
    int cells(double a, double b) =>
        math.min(across, math.max(1, ((b - a) / size).ceil()));
    return _Grid(x0, y0, z0, size, cells(x0, x1), cells(y0, y1), cells(z0, z1));
  }

  final double x, y, z, size;
  final int nx, ny, nz;

  int get count => nx * ny * nz;

  static int _at(double v, int n) =>
      v <= 0 ? 0 : (v >= n - 1 ? n - 1 : v.toInt());

  /// -1 for a point that isn't one.
  int cellOf(Float32List p, int i) {
    final px = p[i * 3], py = p[i * 3 + 1], pz = p[i * 3 + 2];
    if (!(px + py + pz).isFinite) return -1;
    return (_at((pz - z) / size, nz) * ny + _at((py - y) / size, ny)) * nx +
        _at((px - x) / size, nx);
  }
}
