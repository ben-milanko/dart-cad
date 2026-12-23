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
    // Its longest direction, from how the points are spread.
    var xx = 0.0, xy = 0.0, yy = 0.0;
    for (final i in samples) {
      final q = f.local(s.at(i));
      xx += q.x * q.x;
      xy += q.x * q.y;
      yy += q.y * q.y;
    }
    final a = math.atan2(2 * xy, xx - yy) / 2;
    frame = frameAt(point, normal, f.x * math.cos(a) + f.y * math.sin(a));
    final flat = Float64List(samples.length * 2);
    final x = Float64List(samples.length), y = Float64List(samples.length);
    for (final (k, i) in samples.indexed) {
      final q = frame.local(s.at(i));
      flat[k * 2] = x[k] = q.x;
      flat[k * 2 + 1] = y[k] = q.y;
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
  final left = <int>[
    for (var i = 0; i < s.length; i++)
      if (s.way(i) != CadVec3.zero) i,
  ];
  final least = math.max(40, s.length ~/ 1500);
  final taken = Uint8List(s.length);
  var misses = 0;
  while (left.length > least && misses < 12 && out.length < 200) {
    final step = math.max(1, left.length ~/ 5000);
    final some = [
      for (var i = random.nextInt(step); i < left.length; i += step) left[i],
    ];
    (CadVec3, CadVec3)? best;
    var most = 0;
    for (var tries = 0; tries < 80; tries++) {
      final i = left[random.nextInt(left.length)];
      final n = s.way(i);
      final p = s.at(i);
      // Not those of the sheet's other side.
      final near = s.near.within(p, s.spacing * 7).where((j) {
        if (taken[j] != 0 || s.way(j).dot(n).abs() < 0.8) return false;
        final d = s.at(j) - p;
        return d.dot(n).abs() < off + d.length * 0.08;
      });
      final f = s.planeOf(near);
      if (f == null || f.off > off) continue;
      var normal = f.normal * (f.normal.dot(n) < 0 ? -1 : 1);
      var point = f.point;
      // Fitted again to all that is near it, as few points say little about
      // its direction.
      for (var k = 0; k < 2; k++) {
        final g = s.planeOf(some.where((j) => _on(s, j, point, normal, off)));
        if (g == null) break;
        normal = g.normal * (g.normal.dot(normal) < 0 ? -1 : 1);
        point = g.point;
      }
      var count = 0;
      for (final j in some) {
        if (_on(s, j, point, normal, off)) count++;
      }
      if (count > most) (most, best) = (count, (point, normal));
    }
    if (best == null) break;
    var (point, normal) = best;
    var on = <int>[];
    for (var k = 0; k < 3; k++) {
      on = [
        for (final j in left)
          if (_on(s, j, point, normal, off)) j,
      ];
      final g = s.planeOf(on);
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
      final g = s.planeOf(p)!;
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

bool _on(Samples s, int j, CadVec3 point, CadVec3 normal, double off) {
  final o = j * 3;
  final d =
      (s.p[o] - point.x) * normal.x +
      (s.p[o + 1] - point.y) * normal.y +
      (s.p[o + 2] - point.z) * normal.z;
  if (d.abs() > off) return false;
  final facing =
      s.n[o] * normal.x + s.n[o + 1] * normal.y + s.n[o + 2] * normal.z;
  return (s.outward ? facing : facing.abs()) > 0.93;
}

/// Splits samples of a plane where nothing joins them, most first.
List<List<int>> _connected(
  Samples s,
  List<int> of,
  CadVec3 point,
  CadVec3 normal,
) {
  final f = frameAt(point, normal);
  final size = s.spacing * 2.5;
  final cells = <(int, int), List<int>>{};
  for (final i in of) {
    final q = f.local(s.at(i));
    (cells[((q.x / size).floor(), (q.y / size).floor())] ??= []).add(i);
  }
  final out = <List<int>>[];
  while (cells.isNotEmpty) {
    final todo = [cells.keys.first];
    final piece = <int>[...cells.remove(todo.first)!];
    while (todo.isNotEmpty) {
      final (x, y) = todo.removeLast();
      for (var dx = -1; dx <= 1; dx++) {
        for (var dy = -1; dy <= 1; dy++) {
          final k = (x + dx, y + dy);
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
