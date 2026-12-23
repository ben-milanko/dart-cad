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
  for (final grow in [1, 1, 1, 0, 0, 0]) {
    final next = Uint8List.fromList(bright);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (bright[i] == grow) continue;
        if (x > 0 && bright[i - 1] == grow ||
            x < w - 1 && bright[i + 1] == grow ||
            y > 0 && bright[i - w] == grow ||
            y < h - 1 && bright[i + w] == grow) {
          next[i] = grow;
        }
      }
    }
    bright = next;
  }
  // The largest bright patch.
  final seen = Uint8List(n);
  var paper = <int>[];
  for (var i = 0; i < n; i++) {
    if (seen[i] != 0 || bright[i] == 0) continue;
    final patch = [i];
    seen[i] = 1;
    for (var k = 0; k < patch.length; k++) {
      final x = patch[k] % w, y = patch[k] ~/ w;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final u = x + dx, v = y + dy;
        if (u < 0 || v < 0 || u >= w || v >= h) continue;
        final j = v * w + u;
        if (seen[j] == 0 && bright[j] != 0) {
          seen[j] = 1;
          patch.add(j);
        }
      }
    }
    if (patch.length > paper.length) paper = patch;
  }
  if (paper.length < n * 0.15) return whole;
  // Its farthest points towards the picture's corners, and then those that
  // take in the most, for a sheet that is turned.
  Pt farthest(double dx, double dy) {
    var best = paper.first, most = double.negativeInfinity;
    for (final i in paper) {
      final v = (i % w) * dx + (i ~/ w) * dy;
      if (v > most) (best, most) = (i, v);
    }
    return (x: (best % w).toDouble(), y: (best ~/ w).toDouble());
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
  for (var y = 0, i = 0; y < height; y++) {
    for (var x = 0; x < width; x++, i++) {
      final q = throughPerspective(p, x.toDouble(), y.toDouble());
      light[i] = photo.at(q.x, q.y).round();
    }
  }
  return Photo(width, height, light);
}
