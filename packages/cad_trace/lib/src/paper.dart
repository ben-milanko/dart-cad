import 'dart:math' as math;
import 'dart:typed_data';

import 'photo.dart';
import 'solve.dart';

/// The corners of a sheet of paper in [photo], in pixels: top left, top
/// right, bottom right, bottom left. Those of the photo itself when it shows
/// nothing but the sheet, as a scan does.
List<Pt> findPaper(Photo photo) {
  final small = photo.shrunk(
    math.max(1, math.max(photo.width, photo.height) ~/ 400),
  );
  final by = photo.width / small.width;
  final w = small.width, h = small.height;
  final whole = <Pt>[
    (x: 0, y: 0),
    (x: photo.width - 1.0, y: 0),
    (x: photo.width - 1.0, y: photo.height - 1.0),
    (x: 0, y: photo.height - 1.0),
  ];
  // Paper is the brighter side of the cut that parts the picture best.
  final counts = Int32List(256);
  for (final v in small.light) {
    // By the root, or everything dark would be one step.
    counts[math.sqrt(v / 65535 * 65025).floor().clamp(0, 255)]++;
  }
  final n = small.light.length;
  var all = 0.0;
  for (var i = 0; i < 256; i++) {
    all += i * counts[i];
  }
  var below = 0, sum = 0.0, most = -1.0, cut = 0;
  for (var i = 0; i < 255; i++) {
    below += counts[i];
    sum += i * counts[i];
    if (below == 0 || below == n) continue;
    final gap = (all - sum) / (n - below) - sum / below;
    final v = below * (n - below) * gap * gap;
    if (v > most) (most, cut) = (v, i);
  }
  final level = math.pow((cut + 1) / 255, 2) * 65535;
  // Lines drawn on it, a frame above all, would part it.
  var bright = Uint8List(n);
  for (var i = 0; i < n; i++) {
    if (small.light[i] >= level) bright[i] = 1;
  }
  var next = Uint8List(n);
  for (final grow in const [1, 1, 1, 0, 0, 0]) {
    next.setAll(0, bright);
    for (var y = 0; y < h; y++) {
      final row = y * w;
      final hasUp = y > 0;
      final hasDown = y < h - 1;
      for (var x = 0; x < w; x++) {
        final i = row + x;
        if (bright[i] == grow) continue;
        if ((x > 0 && bright[i - 1] == grow) ||
            (x < w - 1 && bright[i + 1] == grow) ||
            (hasUp && bright[i - w] == grow) ||
            (hasDown && bright[i + w] == grow)) {
          next[i] = grow;
        }
      }
    }
    final tmp = bright;
    bright = next;
    next = tmp;
  }
  // The largest bright patch.
  final seen = Uint8List(n);
  var paper = <int>[];
  for (var i = 0; i < n; i++) {
    if (seen[i] != 0 || bright[i] == 0) continue;
    final patch = <int>[i];
    seen[i] = 1;
    for (var k = 0; k < patch.length; k++) {
      final at = patch[k];
      final y = at ~/ w;
      final x = at - y * w;
      if (x + 1 < w && seen[at + 1] == 0 && bright[at + 1] != 0) {
        seen[at + 1] = 1;
        patch.add(at + 1);
      }
      if (x > 0 && seen[at - 1] == 0 && bright[at - 1] != 0) {
        seen[at - 1] = 1;
        patch.add(at - 1);
      }
      if (y + 1 < h && seen[at + w] == 0 && bright[at + w] != 0) {
        seen[at + w] = 1;
        patch.add(at + w);
      }
      if (y > 0 && seen[at - w] == 0 && bright[at - w] != 0) {
        seen[at - w] = 1;
        patch.add(at - w);
      }
    }
    if (patch.length > paper.length) paper = patch;
  }
  if (paper.length < n * 0.15) return whole;
  // Row endpoints contain every extreme point in any direction.
  final rowMin = Int32List(h)..fillRange(0, h, w);
  final rowMax = Int32List(h)..fillRange(0, h, -1);
  for (final i in paper) {
    final y = i ~/ w;
    final x = i - y * w;
    if (x < rowMin[y]) rowMin[y] = x;
    if (x > rowMax[y]) rowMax[y] = x;
  }
  final hullX = <double>[];
  final hullY = <double>[];
  for (var y = 0; y < h; y++) {
    final hi = rowMax[y];
    if (hi < 0) continue;
    final dy = y.toDouble();
    final lo = rowMin[y];
    hullX.add(lo.toDouble());
    hullY.add(dy);
    if (hi != lo) {
      hullX.add(hi.toDouble());
      hullY.add(dy);
    }
  }
  // Its farthest points towards the picture's corners, and then those that
  // take in the most, for a sheet that is turned.
  Pt farthest(double dx, double dy) {
    var bestX = hullX[0], bestY = hullY[0], most = double.negativeInfinity;
    for (var i = 0; i < hullX.length; i++) {
      final hx = hullX[i], hy = hullY[i];
      final v = hx * dx + hy * dy;
      if (v > most) {
        most = v;
        bestX = hx;
        bestY = hy;
      }
    }
    return (x: bestX, y: bestY);
  }

  double area(List<Pt> p) {
    var a = 0.0;
    for (var i = 0; i < 4; i++) {
      final q = p[(i + 1) % 4];
      a += p[i].x * q.y - q.x * p[i].y;
    }
    return a / 2;
  }

  var corners = <Pt>[], largest = 0.0;
  for (var turn = -40; turn <= 40; turn += 10) {
    final some = [
      for (final quarter in const [225, 315, 45, 135])
        farthest(
          math.cos((quarter + turn) * math.pi / 180),
          math.sin((quarter + turn) * math.pi / 180),
        ),
    ];
    final a = area(some);
    if (a > largest) (corners, largest) = (some, a);
  }
  // Something with other than four straight sides, or no table round it.
  final touches = corners
      .where((p) => p.x < 2 || p.y < 2 || p.x > w - 3 || p.y > h - 3)
      .length;
  if (largest < n * 0.15 || largest > n * 0.97 || touches > 2) return whole;
  if (paper.length < largest * 0.75) return whole;
  return snapToPaper(photo, [
    for (final p in corners)
      (x: (p.x + 0.5) * by - 0.5, y: (p.y + 0.5) * by - 0.5),
  ], math.max(8, by * 2.5));
}

/// [corners] moved to where the sheet's sides meet, by finding each side
/// again within [reach] pixels of where it was.
List<Pt> snapToPaper(Photo photo, List<Pt> corners, double reach) {
  final sides = <({Pt on, double dx, double dy})?>[];
  for (var i = 0; i < 4; i++) {
    final a = corners[i], b = corners[(i + 1) % 4];
    final long = distance(a, b);
    final nx = -(b.y - a.y) / long, ny = (b.x - a.x) / long;
    var points = <Pt>[];
    for (var k = 0; k < 80; k++) {
      final t = 0.05 + 0.9 * k / 79;
      final x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t;
      double at(double s) => photo.at(x + nx * s, y + ny * s);
      // Where paper is on one side, inwards, and table on the other.
      var best = 0.0, most = 0.0;
      for (var s = -reach; s <= reach; s += 0.5) {
        final step = at(s + 1) + at(s + 2) - at(s - 1) - at(s - 2);
        if (step > most) (best, most) = (s, step);
      }
      final low = at(best - 4), high = at(best + 4);
      if (high < low * 1.15 || most <= 0) continue;
      final half = (low + high) / 2;
      for (var s = best - 4; s < best + 4; s += 0.25) {
        if (at(s) <= half && at(s + 0.25) > half) {
          points.add((x: x + nx * (s + 0.125), y: y + ny * (s + 0.125)));
          break;
        }
      }
    }
    // Things that lie over the edge don't count.
    for (var round = 0; round < 4 && points.length > 8; round++) {
      final l = fitLine(points);
      double off(Pt p) => ((p.x - l.on.x) * l.dy - (p.y - l.on.y) * l.dx).abs();
      final offs = [for (final p in points) off(p)]..sort();
      final most = math.max(1, offs[offs.length ~/ 2] * 3);
      points = [
        for (final p in points)
          if (off(p) <= most) p,
      ];
    }
    sides.add(points.length < 20 ? null : fitLine(points));
  }
  return [
    for (var i = 0; i < 4; i++)
      () {
        final u = sides[(i + 3) % 4], v = sides[i];
        if (u == null || v == null) return corners[i];
        final d = u.dx * v.dy - u.dy * v.dx;
        if (d.abs() < 0.2) return corners[i];
        final t = ((v.on.x - u.on.x) * v.dy - (v.on.y - u.on.y) * v.dx) / d;
        final p = (x: u.on.x + u.dx * t, y: u.on.y + u.dy * t);
        return distance(p, corners[i]) < reach * 2 ? p : corners[i];
      }(),
  ];
}

/// The part of [photo] between four [corners], in the order of [findPaper],
/// as seen from straight above. [ratio] is its width over its height; null
/// goes by how it looks.
Photo straighten(Photo photo, List<Pt> corners, {double? ratio}) {
  final [a, b, c, d] = corners;
  final across = math.max(distance(a, b), distance(d, c));
  final down = math.max(distance(a, d), distance(b, c));
  var w = math.max(across, ratio == null ? 0 : down * ratio);
  var h = ratio == null ? down : w / ratio;
  final less = math.min(1.0, math.sqrt(12e6 / math.max(w * h, 1)));
  w = math.max(16, w * less);
  h = math.max(16, h * less);
  final width = w.round(), height = h.round();
  final p = perspective([
    (x: 0, y: 0),
    (x: width - 1.0, y: 0),
    (x: width - 1.0, y: height - 1.0),
    (x: 0, y: height - 1.0),
  ], corners);
  if (p == null) return photo;
  final light = Uint16List(width * height);
  final p0 = p[0], p1 = p[1], p2 = p[2];
  final p3 = p[3], p4 = p[4], p5 = p[5];
  final p6 = p[6], p7 = p[7], p8 = p[8];
  final pw = photo.width, ph = photo.height;
  final maxX = pw - 1.0, maxY = ph - 1.0;
  final maxIx = pw - 2, maxIy = ph - 2;
  final pLight = photo.light;
  for (var y = 0, i = 0; y < height; y++) {
    final dy = y.toDouble();
    var numX = p1 * dy + p2;
    var numY = p4 * dy + p5;
    var den = p7 * dy + p8;
    for (var x = 0; x < width; x++, i++, numX += p0, numY += p3, den += p6) {
      final invDen = 1.0 / den;
      final qx = numX * invDen;
      final qy = numY * invDen;
      final cx = qx < 0.0 ? 0.0 : (qx > maxX ? maxX : qx);
      final cy = qy < 0.0 ? 0.0 : (qy > maxY ? maxY : qy);
      var ix = cx.toInt();
      if (ix > maxIx) ix = maxIx;
      var iy = cy.toInt();
      if (iy > maxIy) iy = maxIy;
      final fx = cx - ix, fy = cy - iy, fx1 = 1.0 - fx;
      final idx = iy * pw + ix;
      light[i] =
          ((pLight[idx] * fx1 + pLight[idx + 1] * fx) * (1.0 - fy) +
                  (pLight[idx + pw] * fx1 + pLight[idx + pw + 1] * fx) * fy)
              .round();
    }
  }
  return Photo(width, height, light);
}
