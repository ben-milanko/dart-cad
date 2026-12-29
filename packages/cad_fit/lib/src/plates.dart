import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart' show Frame3, RigidMotion, frameAt;

import 'footprint.dart';
import 'samples.dart';

/// A flat part of one side of the sheet.
class Region {
  Region(this.point, this.normal, this.samples);

  CadVec3 point, normal;
  final List<int> samples;

  late Frame3 frame;

  /// Along its longest direction and across it.
  late double length, width;
  late Footprint footprint;

  double heightOf(CadVec3 p) => (p - point).dot(normal);

  void measure(Samples s) {
    final f = frameAt(point, normal);
    final pts = s.p;
    final ox = f.origin.x, oy = f.origin.y, oz = f.origin.z;
    final fxx = f.x.x, fxy = f.x.y, fxz = f.x.z;
    final fyx = f.y.x, fyy = f.y.y, fyz = f.y.z;
    // Its longest direction, from how the points are spread.
    var xx = 0.0, xy = 0.0, yy = 0.0;
    for (var k = 0; k < samples.length; k++) {
      final o = samples[k] * 3;
      final dx = pts[o] - ox, dy = pts[o + 1] - oy, dz = pts[o + 2] - oz;
      final qx = dx * fxx + dy * fxy + dz * fxz;
      final qy = dx * fyx + dy * fyy + dz * fyz;
      xx += qx * qx;
      xy += qx * qy;
      yy += qy * qy;
    }
    final a = math.atan2(2 * xy, xx - yy) / 2;
    frame = frameAt(point, normal, f.x * math.cos(a) + f.y * math.sin(a));
    final fx2x = frame.x.x, fx2y = frame.x.y, fx2z = frame.x.z;
    final fy2x = frame.y.x, fy2y = frame.y.y, fy2z = frame.y.z;
    final n = samples.length;
    final flat = Float64List(n * 2);
    final x = Float64List(n), y = Float64List(n);
    for (var k = 0; k < n; k++) {
      final o = samples[k] * 3;
      final dx = pts[o] - ox, dy = pts[o + 1] - oy, dz = pts[o + 2] - oz;
      final qx = dx * fx2x + dy * fx2y + dz * fx2z;
      final qy = dx * fy2x + dy * fy2y + dz * fy2z;
      flat[k * 2] = x[k] = qx;
      flat[k * 2 + 1] = y[k] = qy;
    }
    x.sort();
    y.sort();
    double extent(Float64List v) =>
        v[(v.length * 0.99).floor()] - v[(v.length * 0.01).floor()];
    length = extent(x);
    width = extent(y);
    footprint = Footprint(flat, s.spacing * 2.2);
  }
}

/// Finds the flat parts, largest first. [off] is how far points may be off
/// a flat surface.
List<Region> findRegions(Samples s, double off) {
  final random = math.Random(4);
  final out = <Region>[];
  final pts = s.p, nrm = s.n;
  final outward = s.outward;
  final left = <int>[
    for (var i = 0, o = 0; i < s.length; i++, o += 3)
      if (nrm[o] != 0 || nrm[o + 1] != 0 || nrm[o + 2] != 0) i,
  ];
  final least = math.max(40, s.length ~/ 1500);
  final taken = Uint8List(s.length);
  final nearBuf = <int>[];
  final fitBuf = <int>[];
  final on = <int>[];
  var someP = Float32List(15003);
  var someN = Float32List(15003);
  final reach7 = s.spacing * 7;
  var misses = 0;
  while (left.length > least && misses < 12 && out.length < 200) {
    final step = math.max(1, left.length ~/ 5000);
    var someLen = 0;
    for (var i = random.nextInt(step); i < left.length; i += step) {
      final o = left[i] * 3;
      final dst = someLen * 3;
      if (dst + 3 > someP.length) {
        someP = Float32List(someP.length * 2)..setRange(0, dst, someP);
        someN = Float32List(someN.length * 2)..setRange(0, dst, someN);
      }
      someP[dst] = pts[o];
      someP[dst + 1] = pts[o + 1];
      someP[dst + 2] = pts[o + 2];
      someN[dst] = nrm[o];
      someN[dst + 1] = nrm[o + 1];
      someN[dst + 2] = nrm[o + 2];
      someLen++;
    }
    final someEnd = someLen * 3;
    (CadVec3, CadVec3)? best;
    var most = 0;
    for (var tries = 0; tries < 80; tries++) {
      final i = left[random.nextInt(left.length)];
      final io = i * 3;
      final px = pts[io], py = pts[io + 1], pz = pts[io + 2];
      final nx = nrm[io], ny = nrm[io + 1], nz = nrm[io + 2];
      // Not those of the sheet's other side.
      s.near.withinInto(px, py, pz, reach7, nearBuf);
      fitBuf.clear();
      for (var a = 0; a < nearBuf.length; a++) {
        final j = nearBuf[a];
        if (taken[j] != 0) continue;
        final jo = j * 3;
        final dot = nrm[jo] * nx + nrm[jo + 1] * ny + nrm[jo + 2] * nz;
        if (dot.abs() < 0.8) continue;
        final dx = pts[jo] - px, dy = pts[jo + 1] - py, dz = pts[jo + 2] - pz;
        final planeD = (dx * nx + dy * ny + dz * nz).abs();
        if (planeD < off + math.sqrt(dx * dx + dy * dy + dz * dz) * 0.08) {
          fitBuf.add(j);
        }
      }
      final f = s.planeOfList(fitBuf);
      if (f == null || f.off > off) continue;
      final sign0 = f.normal.x * nx + f.normal.y * ny + f.normal.z * nz < 0
          ? -1.0
          : 1.0;
      var pnx = f.normal.x * sign0;
      var pny = f.normal.y * sign0;
      var pnz = f.normal.z * sign0;
      var ppx = f.point.x, ppy = f.point.y, ppz = f.point.z;
      // Fitted again to all that is near it, as few points say little about
      // its direction.
      for (var k = 0; k < 2; k++) {
        var cnt = 0;
        var ox = 0.0, oy = 0.0, oz = 0.0;
        var sx = 0.0, sy = 0.0, sz = 0.0;
        var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
        for (var o = 0; o < someEnd; o += 3) {
          final qx = someP[o], qy = someP[o + 1], qz = someP[o + 2];
          final d = (qx - ppx) * pnx + (qy - ppy) * pny + (qz - ppz) * pnz;
          if (d < -off || d > off) continue;
          final facing =
              someN[o] * pnx + someN[o + 1] * pny + someN[o + 2] * pnz;
          if ((outward ? facing : (facing < 0 ? -facing : facing)) <= 0.93) {
            continue;
          }
          if (cnt == 0) {
            ox = qx;
            oy = qy;
            oz = qz;
            cnt = 1;
            continue;
          }
          final x = qx - ox, y = qy - oy, z = qz - oz;
          cnt++;
          sx += x;
          sy += y;
          sz += z;
          xx += x * x;
          xy += x * y;
          xz += x * z;
          yy += y * y;
          yz += y * z;
          zz += z * z;
        }
        if (cnt < 5) break;
        final inv = 1.0 / cnt;
        final mx = sx * inv, my = sy * inv, mz = sz * inv;
        final gNormal = Samples.flattestNormal(
          xx * inv - mx * mx,
          xy * inv - mx * my,
          xz * inv - mx * mz,
          yy * inv - my * my,
          yz * inv - my * mz,
          zz * inv - mz * mz,
        );
        final sg = gNormal.x * pnx + gNormal.y * pny + gNormal.z * pnz < 0
            ? -1.0
            : 1.0;
        pnx = gNormal.x * sg;
        pny = gNormal.y * sg;
        pnz = gNormal.z * sg;
        ppx = ox + mx;
        ppy = oy + my;
        ppz = oz + mz;
      }
      var count = 0;
      for (var o = 0; o < someEnd; o += 3) {
        final d =
            (someP[o] - ppx) * pnx +
            (someP[o + 1] - ppy) * pny +
            (someP[o + 2] - ppz) * pnz;
        if (d < -off || d > off) continue;
        final facing = someN[o] * pnx + someN[o + 1] * pny + someN[o + 2] * pnz;
        if ((outward ? facing : (facing < 0 ? -facing : facing)) > 0.93) {
          count++;
        }
      }
      if (count > most) {
        most = count;
        best = (CadVec3(ppx, ppy, ppz), CadVec3(pnx, pny, pnz));
      }
    }
    if (best == null) break;
    var (point, normal) = best;
    for (var k = 0; k < 3; k++) {
      on.clear();
      final ppx = point.x, ppy = point.y, ppz = point.z;
      final pnx = normal.x, pny = normal.y, pnz = normal.z;
      for (var a = 0; a < left.length; a++) {
        final j = left[a], jo = j * 3;
        final d =
            (pts[jo] - ppx) * pnx +
            (pts[jo + 1] - ppy) * pny +
            (pts[jo + 2] - ppz) * pnz;
        if (d < -off || d > off) continue;
        final facing = nrm[jo] * pnx + nrm[jo + 1] * pny + nrm[jo + 2] * pnz;
        if ((outward ? facing : facing.abs()) > 0.93) on.add(j);
      }
      final g = s.planeOfList(on);
      if (g == null) break;
      normal = g.normal * (g.normal.dot(normal) < 0 ? -1 : 1);
      point = g.point;
    }
    final pieces = _connected(s, on, point, normal);
    if (pieces.isEmpty || pieces.first.length < least) {
      misses++;
      // So that the same one isn't found again.
      for (final p in pieces) {
        for (final j in p) {
          taken[j] = 1;
        }
      }
    }
    for (final p in pieces) {
      if (p.length < least) break;
      final g = s.planeOfList(p)!;
      out.add(
        Region(g.point, g.normal * (g.normal.dot(normal) < 0 ? -1 : 1), p),
      );
      for (final j in p) {
        taken[j] = 1;
      }
    }
    left.removeWhere((j) => taken[j] != 0);
  }
  out.sort((a, b) => b.samples.length.compareTo(a.samples.length));
  for (final r in out) {
    r.measure(s);
  }
  return out;
}

/// Splits samples of a plane where nothing joins them, most first.
List<List<int>> _connected(
  Samples s,
  List<int> of,
  CadVec3 point,
  CadVec3 normal,
) {
  final f = frameAt(point, normal);
  final invSize = 1.0 / (s.spacing * 2.5);
  final pts = s.p;
  final ox = f.origin.x, oy = f.origin.y, oz = f.origin.z;
  final fxx = f.x.x, fxy = f.x.y, fxz = f.x.z;
  final fyx = f.y.x, fyy = f.y.y, fyz = f.y.z;
  const bias = 0x200000;
  const stride = 0x400000;
  final cells = <int, List<int>>{};
  for (var k = 0; k < of.length; k++) {
    final i = of[k], o = i * 3;
    final dx = pts[o] - ox, dy = pts[o + 1] - oy, dz = pts[o + 2] - oz;
    final cx = ((dx * fxx + dy * fxy + dz * fxz) * invSize).floor();
    final cy = ((dx * fyx + dy * fyy + dz * fyz) * invSize).floor();
    final key = (cx + bias) * stride + (cy + bias);
    (cells[key] ??= []).add(i);
  }
  final out = <List<int>>[];
  final todo = <int>[];
  while (cells.isNotEmpty) {
    final start = cells.keys.first;
    todo
      ..clear()
      ..add(start);
    final piece = <int>[...cells.remove(start)!];
    while (todo.isNotEmpty) {
      final key = todo.removeLast();
      final x = key ~/ stride - bias;
      final y = key % stride - bias;
      for (var dx = -1; dx <= 1; dx++) {
        final kx = (x + dx + bias) * stride;
        for (var dy = -1; dy <= 1; dy++) {
          final k = kx + (y + dy + bias);
          final more = cells.remove(k);
          if (more == null) continue;
          piece.addAll(more);
          todo.add(k);
        }
      }
    }
    out.add(piece);
  }
  return out..sort((a, b) => b.length.compareTo(a.length));
}

/// How thick the sheet is, from the distances between the two sides of it,
/// or else from how wide the faces along its edges are. Null when neither
/// was scanned.
double? findThickness(Samples s, List<Region> regions, double off) {
  final found = <(double, double)>[];
  final least = regions.first.samples.length * 0.02;
  for (final (i, a) in regions.indexed) {
    for (final b in regions.skip(i + 1)) {
      if (b.samples.length < least) break;
      final d = a.normal.dot(b.normal);
      if (s.outward ? d > -0.999 : d.abs() < 0.999) continue;
      final (under, share) = _under(s, a, b);
      final t = under.abs();
      if (share < 0.4 || t < off || s.outward && under > 0) continue;
      final area = share * b.samples.length * s.spacing * s.spacing;
      // Opposite walls of a box are too far apart for their size.
      if (t > 0.2 * math.sqrt(area)) continue;
      found.add((t, area));
    }
  }
  if (found.isEmpty) {
    for (final r in regions) {
      if (r.width > r.length * 0.2 || r.width < s.spacing) continue;
      // The edge of a larger face that is square to it.
      final edge = regions.any(
        (p) =>
            p.width > r.width * 4 &&
            p.normal.dot(r.normal).abs() < 0.05 &&
            p.frame.x.dot(r.frame.y).abs() < 0.05 &&
            p.frame.y.dot(r.frame.y).abs() < 0.05 &&
            p.heightOf(r.point).abs() < r.width * 0.8,
      );
      if (edge) found.add((r.width / 0.98, r.length));
    }
  }
  if (found.isEmpty) return null;
  found.sort((a, b) => a.$1.compareTo(b.$1));
  // The least that much of the area agrees on.
  final all = found.fold(0.0, (sum, f) => sum + f.$2);
  for (final (t, _) in found) {
    final same = [
      for (final f in found)
        if (f.$1 >= t && f.$1 < t * 1.12 + off * 0.3) f,
    ];
    final area = same.fold(0.0, (sum, f) => sum + f.$2);
    if (area < all * 0.25) continue;
    return same.fold(0.0, (sum, f) => sum + f.$1 * f.$2) / area;
  }
  return null;
}

/// How high [b] is over [a], and which share of it is over it.
(double, double) _under(Samples s, Region a, Region b) {
  final step = math.max(1, b.samples.length ~/ 500);
  var count = 0, over = 0, sum = 0.0;
  for (var k = 0; k < b.samples.length; k += step) {
    final q = a.frame.local(s.at(b.samples[k]));
    count++;
    if (!a.footprint.covers(q.x, q.y)) continue;
    over++;
    sum += q.z;
  }
  return (over == 0 ? double.infinity : sum / over, over / count);
}

/// A flat piece of the sheet.
class Plate {
  Plate(this.point, this.normal, this.side, this.regions);

  /// On the face that was seen, or in the middle once [settled].
  CadVec3 point;
  CadVec3 normal;

  /// Where the material is, 1 for along the normal, or 0 when that isn't
  /// known.
  int side;
  final List<Region> regions;
  bool settled = false;

  int get size => regions.fold(0, (sum, r) => sum + r.samples.length);

  /// The point in the middle of the sheet if the material is at [side].
  CadVec3 middle(int side, double thickness) =>
      settled ? point : point + normal * (side * thickness / 2);

  void settle(int side, double thickness) {
    point = middle(side, thickness);
    settled = true;
    if (this.side == 0) this.side = side;
  }

  void turn() {
    normal = normal * -1;
    side = -side;
  }

  double heightOf(CadVec3 p) => (p - point).dot(normal);
}

/// Puts together the regions that are the two sides of one piece, or parts
/// of the same side.
List<Plate> findPlates(
  Samples s,
  List<Region> regions,
  double thickness,
  double off,
) {
  final wide = [
    for (final r in regions)
      if (math.min(r.width, r.footprint.widest) > thickness * 1.7) r,
  ];
  // How many sheets up each one is from the first of its piece.
  final piece = <Region, List<(Region, int)>>{
    for (final r in wide) r: [(r, 0)],
  };
  final slack = math.max(off, thickness * 0.2);
  for (final (i, a) in wide.indexed) {
    for (final b in wide.skip(i + 1)) {
      final d = a.normal.dot(b.normal);
      if (d.abs() < 0.999 || piece[a] == piece[b]) continue;
      final (up, share) = _under(s, a, b);
      int? steps;
      if (share > 0.25 && (up.abs() - thickness).abs() < slack) {
        if (!s.outward || d < 0 && up < 0) steps = up > 0 ? 1 : -1;
      } else if (share == 0 && (!s.outward || d > 0)) {
        final near = b.samples.where((i) {
          final q = a.frame.local(s.at(i));
          return q.z.abs() < off * 1.5 &&
              a.footprint.covers(q.x, q.y, s.spacing * 6);
        });
        if (near.length > 3) steps = 0;
      }
      if (steps == null) continue;
      // Both in the direction of the first of a's piece.
      final into = piece[a]!, from = piece[b]!;
      final ownA = into.firstWhere((e) => e.$1 == a).$2;
      final ownB = from.firstWhere((e) => e.$1 == b).$2;
      final signA = into.first.$1.normal.dot(a.normal) < 0 ? -1 : 1;
      final sign = into.first.$1.normal.dot(from.first.$1.normal) < 0 ? -1 : 1;
      for (final (r, n) in from) {
        into.add((r, ownA + steps * signA + (n - ownB) * sign));
        piece[r] = into;
      }
    }
  }
  final plates = <Plate>[];
  for (final members in piece.values.toSet()) {
    final first = members.first.$1;
    final counts = <int, int>{};
    for (final (r, n) in members) {
      counts[n] = (counts[n] ?? 0) + r.samples.length;
    }
    // The two neighbouring levels with most.
    var low = 0, most = -1;
    for (final n in counts.keys) {
      for (final l in [n - 1, n]) {
        final sum = (counts[l] ?? 0) + (counts[l + 1] ?? 0);
        if (sum > most) (low, most) = (l, sum);
      }
    }
    final base = counts.containsKey(low) ? low : low + 1;
    final level = <int, int>{};
    for (final (r, n) in members) {
      if (n != low && n != low + 1) continue;
      for (final i in r.samples) {
        level[i] = n - base;
      }
    }
    final f = s.planeOf(
      level.keys,
      (i) => s.at(i) - first.normal * (level[i]! * thickness),
    )!;
    final normal = f.normal * (f.normal.dot(first.normal) < 0 ? -1 : 1);
    final both = counts.containsKey(low) && counts.containsKey(low + 1);
    plates.add(
      Plate(
        f.point,
        normal,
        both
            ? 1
            : s.outward
            ? -1
            : 0,
        [for (final (r, _) in members) r],
      ),
    );
  }
  return plates..sort((a, b) => b.size.compareTo(a.size));
}
