import 'dart:math' as math;
import 'dart:typed_data';

import 'marker_sheet.dart';
import 'photo.dart';
import 'solve.dart';

/// A marker seen in a photo.
class FoundMarker {
  const FoundMarker(this.id, this.corners);
  final int id;

  /// Pixels, in the order of [SheetMarker.corners].
  final List<Pt> corners;
}

/// The markers in [photo], each once.
List<FoundMarker> findMarkers(Photo photo) {
  final by = math.max(1, (math.max(photo.width, photo.height) / 1600).ceil());
  final small = photo.shrunk(by);
  final found = <int, (FoundMarker, double)>{};
  for (final q in _darkQuads(small)) {
    final read = _read(small, q);
    if (read == null) continue;
    final (id, turned) = read;
    // The middle of a small pixel is not that of its first one.
    final corners = [
      for (var i = 0; i < 4; i++)
        (
          x: q[(i + turned) % 4].x * by + (by - 1) / 2,
          y: q[(i + turned) % 4].y * by + (by - 1) / 2,
        ),
    ];
    final sharp = _sharpen(photo, corners);
    if (sharp == null) continue;
    final size = distance(sharp[0], sharp[2]);
    if (found[id] case (_, final s)? when s >= size) continue;
    found[id] = (FoundMarker(id, sharp), size);
  }
  return [for (final (m, _) in found.values) m];
}

/// Four-cornered dark shapes, clockwise in the picture.
Iterable<List<Pt>> _darkQuads(Photo p) sync* {
  final w = p.width, h = p.height;
  final w1 = w + 1;
  final light = p.light;
  // Dark next to what is around it, so that shade doesn't matter.
  final sums = Float64List(w1 * (h + 1));
  for (var y = 0; y < h; y++) {
    var row = 0.0;
    final inRow = y * w;
    final prevSum = y * w1 + 1;
    final currSum = (y + 1) * w1 + 1;
    for (var x = 0; x < w; x++) {
      row += light[inRow + x];
      sums[currSum + x] = sums[prevSum + x] + row;
    }
  }
  final reach = math.max(12, math.max(w, h) ~/ 20);
  final dark = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = y > reach ? y - reach : 0;
    final y1 = y + reach + 1 < h ? y + reach + 1 : h;
    final y0Row = y0 * w1;
    final y1Row = y1 * w1;
    final dy = y1 - y0;
    final inRow = y * w;
    for (var x = 0; x < w; x++) {
      final x0 = x > reach ? x - reach : 0;
      final x1 = x + reach + 1 < w ? x + reach + 1 : w;
      final areaSum =
          sums[y1Row + x1] -
          sums[y0Row + x1] -
          sums[y1Row + x0] +
          sums[y0Row + x0];
      if (light[inRow + x] * ((x1 - x0) * dy) < areaSum * 0.6) {
        dark[inRow + x] = 1;
      }
    }
  }
  final todo = <int>[];
  final rowMin = Int32List(h)..fillRange(0, h, w);
  final rowMax = Int32List(h)..fillRange(0, h, -1);
  final total = dark.length;
  for (var start = 0; start < total; start++) {
    if (dark[start] != 1) continue;
    dark[start] = 2;
    todo.add(start);
    // The ends of each row are enough for the outside.
    var yMin = h, yMax = -1, rows = 0, count = 0;
    while (todo.isNotEmpty) {
      final i = todo.removeLast();
      count++;
      final y = i ~/ w;
      final x = i - y * w;
      if (rowMax[y] < 0) {
        rowMin[y] = x;
        rowMax[y] = x;
        rows++;
        if (y < yMin) yMin = y;
        if (y > yMax) yMax = y;
      } else {
        if (x < rowMin[y]) rowMin[y] = x;
        if (x > rowMax[y]) rowMax[y] = x;
      }
      if (x > 0 && dark[i - 1] == 1) {
        dark[i - 1] = 2;
        todo.add(i - 1);
      }
      if (x < w - 1 && dark[i + 1] == 1) {
        dark[i + 1] = 2;
        todo.add(i + 1);
      }
      if (y > 0 && dark[i - w] == 1) {
        dark[i - w] = 2;
        todo.add(i - w);
      }
      if (y < h - 1 && dark[i + w] == 1) {
        dark[i + w] = 2;
        todo.add(i + w);
      }
    }
    if (count < 80 || rows < 10) {
      for (var y = yMin; y <= yMax; y++) {
        rowMin[y] = w;
        rowMax[y] = -1;
      }
      continue;
    }
    final pts = <Pt>[];
    for (var y = yMin; y <= yMax; y++) {
      final hi = rowMax[y];
      if (hi >= 0) {
        final dy = y.toDouble();
        pts.add((x: rowMin[y].toDouble(), y: dy));
        pts.add((x: hi.toDouble(), y: dy));
        rowMin[y] = w;
        rowMax[y] = -1;
      }
    }
    final quad = _quad(pts);
    if (quad != null) yield quad;
  }
}

List<Pt>? _quad(List<Pt> points) {
  var mx = 0.0, my = 0.0;
  for (final p in points) {
    mx += p.x / points.length;
    my += p.y / points.length;
  }
  Pt farthest(double Function(Pt) how) {
    var best = points.first, most = double.negativeInfinity;
    for (final p in points) {
      final d = how(p);
      if (d > most) (best, most) = (p, d);
    }
    return best;
  }

  double side(Pt a, Pt b, Pt p) =>
      (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
  final a = farthest((p) => distance(p, (x: mx, y: my)));
  final c = farthest((p) => distance(p, a));
  final b = farthest((p) => -side(a, c, p));
  final d = farthest((p) => side(a, c, p));
  // With y down, a positive side is clockwise.
  final q = [a, b, c, d];
  var area = 0.0, longest = 0.0, shortest = double.infinity;
  for (var i = 0; i < 4; i++) {
    final e = q[i], f = q[(i + 1) % 4];
    area += (e.x * f.y - f.x * e.y) / 2;
    longest = math.max(longest, distance(e, f));
    shortest = math.min(shortest, distance(e, f));
  }
  if (shortest < 8 || longest > shortest * 4 || area <= 0) return null;
  // Nothing sticks out of a real one.
  for (final p in points) {
    for (var i = 0; i < 4; i++) {
      final e = q[i], f = q[(i + 1) % 4];
      if (side(e, f, p) / distance(e, f) < -math.max(2, shortest * 0.08)) {
        return null;
      }
    }
  }
  return q;
}

const _unit = <Pt>[(x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1)];

/// Which marker [quad] is, and which of its corners is the top left.
(int, int)? _read(Photo p, List<Pt> quad) {
  final h = perspective(_unit, quad);
  if (h == null) return null;
  final cells = <double>[];
  for (var row = 0; row < markerCells; row++) {
    for (var column = 0; column < markerCells; column++) {
      var sum = 0.0;
      for (final (dx, dy) in const [
        (0.5, 0.5),
        (0.35, 0.35),
        (0.65, 0.35),
        (0.35, 0.65),
        (0.65, 0.65),
      ]) {
        final at = throughPerspective(
          h,
          (column + dx) / markerCells,
          (row + dy) / markerCells,
        );
        sum += p.at(at.x, at.y) / 5;
      }
      cells.add(sum);
    }
  }
  final low = cells.reduce(math.min), high = cells.reduce(math.max);
  if (high < low * 2) return null;
  final middle = (low + high) / 2;
  var code = 0, whiteBorder = 0;
  for (var row = 0; row < markerCells; row++) {
    for (var column = 0; column < markerCells; column++) {
      final black = cells[row * markerCells + column] < middle;
      if (row == 0 || row == 6 || column == 0 || column == 6) {
        if (!black) whiteBorder++;
      } else if (black) {
        code |= 1 << ((row - 1) * 5 + column - 1);
      }
    }
  }
  if (whiteBorder > 1) return null;
  for (var turned = 0; turned < 4; turned++) {
    for (var id = 0; id < markerCodes.length; id++) {
      if (differingBits(code, markerCodes[id]) <= 2) {
        // Turning what was read by quarters until it matches turns the
        // corners back by as many.
        return (id, (4 - turned) % 4);
      }
    }
    code = turnedCode(code);
  }
  return null;
}

/// [corners] to a small part of a pixel, from the lines along the sides.
List<Pt>? _sharpen(Photo p, List<Pt> corners) {
  final lines = <({Pt on, double dx, double dy})>[];
  for (var i = 0; i < 4; i++) {
    final a = corners[i], b = corners[(i + 1) % 4];
    final long = distance(a, b);
    final dx = (b.x - a.x) / long, dy = (b.y - a.y) / long;
    // Inside is to the right with y down, so this points out.
    final nx = dy, ny = -dx;
    final cell = long / markerCells;
    final reach = math.max(3.0, cell * 0.6);
    final edge = <Pt>[];
    final n = math.max(12, math.min(60, long ~/ 2));
    for (var k = 0; k < n; k++) {
      final t = 0.08 + 0.84 * k / (n - 1);
      final x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t;
      final at = edgeAlong(p, x, y, nx, ny, reach);
      if (at != null) edge.add((x: x + nx * at, y: y + ny * at));
    }
    if (edge.length < n / 2) return null;
    var line = fitLine(edge);
    double off(Pt q) =>
        ((q.x - line.on.x) * line.dy - (q.y - line.on.y) * line.dx).abs();
    final offs = [for (final q in edge) off(q)]..sort();
    final most = math.max(0.15, offs[offs.length ~/ 2] * 3);
    final good = [
      for (final q in edge)
        if (off(q) <= most) q,
    ];
    if (good.length >= 6) line = fitLine(good);
    lines.add(line);
  }
  final out = <Pt>[];
  for (var i = 0; i < 4; i++) {
    final l = lines[(i + 3) % 4], m = lines[i];
    final cross = l.dx * m.dy - l.dy * m.dx;
    if (cross.abs() < 0.1) return null;
    final t = ((m.on.x - l.on.x) * m.dy - (m.on.y - l.on.y) * m.dx) / cross;
    out.add((x: l.on.x + l.dx * t, y: l.on.y + l.dy * t));
    if (distance(out.last, corners[i]) > distance(corners[0], corners[2]) / 8) {
      return null;
    }
  }
  return out;
}

/// How far along [nx], [ny] from a point the light passes halfway between
/// what it is [reach] to either side. Null without a clear edge.
double? edgeAlong(
  Photo p,
  double x,
  double y,
  double nx,
  double ny,
  double reach, {
  double least = 0.25,
}) {
  final n = (reach * 4).ceil();
  final step = reach / n;
  final w = p.width, h = p.height;
  final maxX = w - 1.0, maxY = h - 1.0;
  final maxIx = w - 2, maxIy = h - 2;
  final l = p.light;
  final sx = nx * step, sy = ny * step;
  // The levels to either side, away from the edge's blur.
  var inside = 0.0, outside = 0.0;
  final flat = math.max(1, n ~/ 3);
  final invFlat = 1.0 / flat;
  var px = x - sx * n, py = y - sy * n;
  var qx = x + sx * n, qy = y + sy * n;
  for (var i = 0; i < flat; i++, px += sx, py += sy, qx -= sx, qy -= sy) {
    var cx = px < 0.0 ? 0.0 : (px > maxX ? maxX : px);
    var cy = py < 0.0 ? 0.0 : (py > maxY ? maxY : py);
    var ix = cx.toInt();
    if (ix > maxIx) ix = maxIx;
    var iy = cy.toInt();
    if (iy > maxIy) iy = maxIy;
    var fx = cx - ix, fy = cy - iy, fx1 = 1.0 - fx;
    var idx = iy * w + ix;
    inside +=
        ((l[idx] * fx1 + l[idx + 1] * fx) * (1.0 - fy) +
            (l[idx + w] * fx1 + l[idx + w + 1] * fx) * fy) *
        invFlat;

    cx = qx < 0.0 ? 0.0 : (qx > maxX ? maxX : qx);
    cy = qy < 0.0 ? 0.0 : (qy > maxY ? maxY : qy);
    ix = cx.toInt();
    if (ix > maxIx) ix = maxIx;
    iy = cy.toInt();
    if (iy > maxIy) iy = maxIy;
    fx = cx - ix;
    fy = cy - iy;
    fx1 = 1.0 - fx;
    idx = iy * w + ix;
    outside +=
        ((l[idx] * fx1 + l[idx + 1] * fx) * (1.0 - fy) +
            (l[idx + w] * fx1 + l[idx + w + 1] * fx) * fy) *
        invFlat;
  }
  final high = inside > outside ? inside : outside;
  if ((outside - inside).abs() < high * least) return null;
  final middle = (inside + outside) * 0.5;
  final up = outside > inside;
  double? best;
  px = x - sx * n;
  py = y - sy * n;
  double sample(double u, double v) {
    final cx = u < 0.0 ? 0.0 : (u > maxX ? maxX : u);
    final cy = v < 0.0 ? 0.0 : (v > maxY ? maxY : v);
    var ix = cx.toInt();
    if (ix > maxIx) ix = maxIx;
    var iy = cy.toInt();
    if (iy > maxIy) iy = maxIy;
    final fx = cx - ix, fy = cy - iy, fx1 = 1.0 - fx;
    final idx = iy * w + ix;
    return (l[idx] * fx1 + l[idx + 1] * fx) * (1.0 - fy) +
        (l[idx + w] * fx1 + l[idx + w + 1] * fx) * fy;
  }

  var before = sample(px, py);
  for (var i = -n + 1; i <= n; i++) {
    px += sx;
    py += sy;
    final now = sample(px, py);
    if (up
        ? before < middle && now >= middle
        : before > middle && now <= middle) {
      final t = (i - 1 + (middle - before) / (now - before)) * step;
      if (best == null || t.abs() < best.abs()) best = t;
    }
    before = now;
  }
  return best;
}
