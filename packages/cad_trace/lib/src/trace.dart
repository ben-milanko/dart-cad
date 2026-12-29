import 'dart:math' as math;
import 'dart:typed_data';

import 'camera.dart';
import 'marker_finder.dart';
import 'marker_sheet.dart';
import 'outline_fit.dart';
import 'photo.dart';
import 'solve.dart';

/// Why [flattenPhoto] can't use a photo.
enum TraceProblem {
  /// Fewer than four markers of one sheet are in it.
  noSheet,

  /// The markers don't lie as they do on a flat sheet.
  notFlat,
}

class TraceException implements Exception {
  const TraceException(this.problem);
  final TraceProblem problem;
  @override
  String toString() => 'TraceException: ${problem.name}';
}

/// The room inside a sheet's markers as seen from straight above.
class FlatPhoto {
  const FlatPhoto(
    this.camera,
    this.sheet,
    this.image,
    this.left,
    this.top,
    this.perMm,
  );

  final SheetCamera camera;
  final MarkerSheet sheet;
  final Photo image;

  /// Where the middle of the first pixel is on the sheet, millimetres.
  final double left, top;

  /// Pixels to a millimetre.
  final double perMm;

  Pt toSheet(double px, double py) =>
      (x: left + px / perMm, y: top - py / perMm);
}

/// Finds the sheet in [photo] and straightens it. [checkWidth] and
/// [checkHeight] are what a ruler reads between the outer edges of the
/// printed squares, as printers seldom keep to size; null when it is as it
/// should be. [focal35] helps to correct for the part's thickness.
FlatPhoto flattenPhoto(
  Photo photo, {
  double? checkWidth,
  double? checkHeight,
  double? focal35,
}) {
  final found = findMarkers(photo);
  final counts = <MarkerSheet, int>{};
  for (final f in found) {
    if (MarkerSheet.withMarker(f.id) case (final sheet, _)?) {
      counts[sheet] = (counts[sheet] ?? 0) + 1;
    }
  }
  if (counts.isEmpty) throw const TraceException(TraceProblem.noSheet);
  final sheet = counts.keys.reduce((a, b) => counts[a]! >= counts[b]! ? a : b);
  final stretchX = (checkWidth ?? sheet.checkWidth) / sheet.checkWidth;
  final stretchY = (checkHeight ?? sheet.checkHeight) / sheet.checkHeight;
  final camera = SheetCamera.fit(
    photo,
    sheet,
    found,
    stretchX: stretchX,
    stretchY: stretchY,
    focal35: focal35,
  );
  if (camera == null) throw const TraceException(TraceProblem.noSheet);
  if (camera.error > 1.5) throw const TraceException(TraceProblem.notFlat);
  final room = sheet.room;
  final left = room.left * stretchX, right = room.right * stretchX;
  final bottom = room.bottom * stretchY, top = room.top * stretchY;
  // As fine as the photo is at its finest, within reason.
  final cx = (left + right) / 2, cy = (bottom + top) / 2;
  final p = camera.toPhoto(cx, cy);
  var perMm = math.max(
    distance(p, camera.toPhoto(cx + 1, cy)),
    distance(p, camera.toPhoto(cx, cy + 1)),
  );
  final area = (right - left) * (top - bottom);
  perMm = math.min(perMm, math.sqrt(12e6 / area));
  final w = ((right - left) * perMm).floor() + 1;
  final h = ((top - bottom) * perMm).floor() + 1;
  final light = Uint16List(w * h);
  final pw = photo.width, ph = photo.height;
  final maxX = pw - 1.0, maxY = ph - 1.0;
  final maxIx = pw - 2, maxIy = ph - 2;
  final pLight = photo.light;
  final invPerMm = 1.0 / perMm;
  // The camera's sums for a few points of each row, and straight between
  // them, which is within a hundredth of a pixel.
  const every = 16;
  const invEvery = 1.0 / every;
  for (var y = 0; y < h; y++) {
    final sy = top - y * invPerMm;
    final rowOut = y * w;
    var a = camera.toPhoto(left, sy);
    for (var x = 0; x < w; x += every) {
      final b = camera.toPhoto(left + (x + every) * invPerMm, sy);
      final dx = (b.x - a.x) * invEvery;
      final dy = (b.y - a.y) * invEvery;
      final end = x + every < w ? x + every : w;
      var px = a.x, py = a.y;
      for (var ox = x; ox < end; ox++, px += dx, py += dy) {
        final cx = px < 0.0 ? 0.0 : (px > maxX ? maxX : px);
        final cy = py < 0.0 ? 0.0 : (py > maxY ? maxY : py);
        var ix = cx.toInt();
        if (ix > maxIx) ix = maxIx;
        var iy = cy.toInt();
        if (iy > maxIy) iy = maxIy;
        final fx = cx - ix, fy = cy - iy, fx1 = 1.0 - fx;
        final idx = iy * pw + ix;
        light[rowOut + ox] =
            ((pLight[idx] * fx1 + pLight[idx + 1] * fx) * (1.0 - fy) +
                    (pLight[idx + pw] * fx1 + pLight[idx + pw + 1] * fx) * fy)
                .round();
      }
      a = b;
    }
  }
  return FlatPhoto(camera, sheet, Photo(w, h, light), left, top, perMm);
}

/// How [traceParts] looks for edges.
class TraceOptions {
  const TraceOptions({
    this.thickness = 0,
    this.threshold,
    this.smallest = 2,
    this.fit = const OutlineFitOptions(),
  });

  /// The part's, millimetres. Its top is nearer the camera than the sheet,
  /// so it looks larger than it is.
  final double thickness;

  /// How dark counts as part, from 0 to 1 of the paper's brightness; null
  /// finds it from the photo.
  final double? threshold;

  /// The width of the smallest hole or part to keep, millimetres.
  final double smallest;
  final OutlineFitOptions fit;
}

/// A part found in a photo.
class TracedPart {
  const TracedPart(this.shape, this.measured, {required this.cutOff});
  final FittedPart shape;

  /// The points the outlines were fitted to, on the sheet.
  final List<List<Pt>> measured;

  /// Whether it runs out of the room inside the markers.
  final bool cutOff;
}

/// What [traceParts] found, the largest part first, and the threshold used.
class PhotoTrace {
  const PhotoTrace(this.parts, this.threshold);
  final List<TracedPart> parts;
  final double threshold;
}

/// Finds the parts on a sheet and fits lines, arcs and circles to them.
PhotoTrace traceParts(
  FlatPhoto flat, [
  TraceOptions options = const TraceOptions(),
]) {
  final paper = _Paper(flat);
  final threshold = options.threshold ?? paper.threshold;
  final loops = _contours(paper, threshold);
  final least = math.pi / 4 * options.smallest * options.smallest;
  final outsides = <(_Traced, List<_Traced>)>[];
  final holes = <_Traced>[];
  for (final l in loops) {
    final area = _area(l.points) / (flat.perMm * flat.perMm);
    if (area.abs() < least) continue;
    if (area > 0) {
      outsides.add((_Traced(l.points, area, l.atEdge), []));
    } else {
      holes.add(_Traced(l.points, area, false));
    }
  }
  outsides.sort((a, b) => a.$1.area.compareTo(b.$1.area));
  for (final h in holes) {
    // The smallest outside round it.
    for (final (o, own) in outsides) {
      if (o.area > -h.area && _inside(h.points.first, o.points)) {
        own.add(h);
        break;
      }
    }
  }
  final parts = <TracedPart>[];
  for (final (outside, own) in outsides.reversed) {
    own.sort((a, b) => a.area.compareTo(b.area));
    final measured = [
      for (final t in [outside, ...own])
        _measure(paper, t.points, options.thickness),
    ];
    parts.add(
      TracedPart(
        fitOutlines(measured, options.fit),
        measured,
        cutOff: outside.atEdge,
      ),
    );
  }
  return PhotoTrace(parts, threshold);
}

class _Traced {
  _Traced(this.points, this.area, this.atEdge);

  /// Pixels of the flat photo.
  final List<Pt> points;
  final double area;
  final bool atEdge;
}

/// The flat photo in proportion to how bright bare paper would be at each
/// place, so that uneven light doesn't move edges.
class _Paper {
  _Paper(this.flat) {
    final p = flat.image;
    // Paper is most of what is near the edge of the room, and what is about
    // as bright as that further in.
    final step = math.max(1, math.max(p.width, p.height) ~/ 160);
    final samples = <(double, double, double)>[];
    for (var y = step ~/ 2; y < p.height; y += step) {
      for (var x = step ~/ 2; x < p.width; x += step) {
        samples.add((
          x / p.width - 0.5,
          y / p.height - 0.5,
          p.at(x + 0.5, y + 0.5),
        ));
      }
    }
    bool rim((double, double, double) s) =>
        s.$1.abs() > 0.44 || s.$2.abs() > 0.44;
    final first = [
      for (final s in samples)
        if (rim(s)) s,
    ];
    final levels = [for (final s in first) s.$3]..sort();
    final usual = levels[(levels.length * 0.7).floor()];
    var use = [
      for (final s in first)
        if ((s.$3 / usual - 1).abs() < 0.35) s,
    ];
    _fit(use, false);
    for (var i = 0; i < 6; i++) {
      final near = i < 2 ? 0.2 : 0.1;
      use = [
        for (final s in samples)
          if ((s.$3 / _bright(s.$1, s.$2) - 1).abs() < near) s,
      ];
      if (use.length < 20) break;
      _fit(use, true);
    }
    threshold = _split([for (final s in samples) s.$3 / _bright(s.$1, s.$2)]);
  }

  final FlatPhoto flat;
  late final double threshold;
  var _k = List.filled(6, 0.0);

  double _bright(double x, double y) => math.max(
    1,
    _k[0] +
        _k[1] * x +
        _k[2] * y +
        _k[3] * x * x +
        _k[4] * x * y +
        _k[5] * y * y,
  );

  void _fit(List<(double, double, double)> samples, bool curved) {
    final n = curved ? 6 : 3;
    final a = [for (var i = 0; i < n; i++) Float64List(n)];
    final b = Float64List(n);
    for (final (x, y, v) in samples) {
      final row = [1.0, x, y, x * x, x * y, y * y];
      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          a[i][j] += row[i] * row[j];
        }
        b[i] += row[i] * v;
      }
    }
    if (solveLinear(a, b) case final k?) {
      _k = [...k, ...List.filled(6 - n, 0.0)];
    }
  }

  double atInt(int px, int py) {
    final img = flat.image;
    return img.light[py * img.width + px] /
        _bright(px / img.width - 0.5, py / img.height - 0.5);
  }

  /// Halfway from the paper to the middle of what isn't paper.
  static double _split(List<double> levels) {
    levels.sort();
    // The cut that makes the two sides most unlike each other.
    final n = levels.length;
    final sums = Float64List(n + 1);
    for (var i = 0; i < n; i++) {
      sums[i + 1] = sums[i] + math.min(levels[i], 1.2);
    }
    var best = 0, most = -1.0;
    for (var i = 1; i < n; i++) {
      final low = sums[i] / i, high = (sums[n] - sums[i]) / (n - i);
      final v = i * (n - i) * (high - low) * (high - low);
      if (v > most) (best, most) = (i, v);
    }
    final part = best == 0 ? 0.0 : levels[best ~/ 2];
    return ((1 + part) / 2).clamp(0.25, 0.85);
  }

  /// Which pixels are part. A pixel of paper all round closes outlines that
  /// run off.
  (Uint8List, int, int) mask(double threshold) {
    final p = flat.image;
    final pw = p.width, ph = p.height;
    final w = pw + 2, h = ph + 2;
    final out = Uint8List(w * h);
    final pLight = p.light;
    final k0 = _k[0], k1 = _k[1], k2 = _k[2];
    final k3 = _k[3], k4 = _k[4], k5 = _k[5];
    final invW = 1.0 / pw, invH = 1.0 / ph;
    for (var y = 0; y < ph; y++) {
      final ny = y * invH - 0.5;
      final rowBase = k0 + k2 * ny + k5 * ny * ny;
      final rowSlope = k1 + k4 * ny;
      final inRow = y * pw;
      final outRow = (y + 1) * w + 1;
      for (var x = 0; x < pw; x++) {
        final nx = x * invW - 0.5;
        var b = rowBase + nx * (rowSlope + k3 * nx);
        if (b < 1.0) b = 1.0;
        if (pLight[inRow + x] < threshold * b) {
          out[outRow + x] = 1;
        }
      }
    }
    return (out, w, h);
  }
}

class _Contour {
  _Contour(this.points, this.atEdge);
  final List<Pt> points;
  final bool atEdge;
}

/// The edges between part and paper: counter-clockwise on the sheet round
/// parts, clockwise round holes.
List<_Contour> _contours(_Paper paper, double threshold) {
  final (mask, w, h) = paper.mask(threshold);
  final image = paper.flat.image;
  // Along the sides between a part's pixel and a paper one, with the part on
  // the left as the sheet is seen; pictures have y down. Each corner between
  // four pixels has one or two ways on.
  const right = 1, down = 2, left = 4, up = 8;
  final ways = Uint8List(w * h);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      if (mask[i] == 0) continue;
      // Corner i is the top left one of pixel i.
      if (mask[i - w] == 0) ways[i + 1] |= left;
      if (mask[i - 1] == 0) ways[i] |= down;
      if (mask[i + w] == 0) ways[i + w] |= right;
      if (mask[i + 1] == 0) ways[i + w + 1] |= up;
    }
  }
  final out = <_Contour>[];
  for (var start = 0; start < ways.length; start++) {
    while (ways[start] != 0) {
      final points = <Pt>[];
      var atEdge = false;
      var at = start, came = 0;
      do {
        final open = ways[at];
        // Where two parts touch at a corner, turn to keep them apart.
        final int way;
        if (came == 0) {
          way = open & -open;
        } else if (came == right) {
          way = (open & up) != 0
              ? up
              : (open & right) != 0
              ? right
              : (open & down) != 0
              ? down
              : open & -open;
        } else if (came == up) {
          way = (open & left) != 0
              ? left
              : (open & up) != 0
              ? up
              : (open & right) != 0
              ? right
              : open & -open;
        } else if (came == left) {
          way = (open & down) != 0
              ? down
              : (open & left) != 0
              ? left
              : (open & up) != 0
              ? up
              : open & -open;
        } else {
          way = (open & right) != 0
              ? right
              : (open & down) != 0
              ? down
              : (open & left) != 0
              ? left
              : open & -open;
        }
        ways[at] &= ~way;
        // The pixels to either side of the step, part first.
        final y = at ~/ w - 1;
        final x = at - (y + 1) * w - 1;
        final int px, py, qx, qy, next;
        if (way == right) {
          px = x;
          py = y - 1;
          qx = x;
          qy = y;
          next = at + 1;
        } else if (way == up) {
          px = x - 1;
          py = y - 1;
          qx = x;
          qy = y - 1;
          next = at - w;
        } else if (way == left) {
          px = x - 1;
          py = y;
          qx = x - 1;
          qy = y - 1;
          next = at - 1;
        } else {
          px = x;
          py = y;
          qx = x - 1;
          qy = y;
          next = at + w;
        }
        if (qx < 0 || qy < 0 || qx >= image.width || qy >= image.height) {
          atEdge = true;
          points.add((x: (px + qx) * 0.5, y: (py + qy) * 0.5));
        } else {
          final a = paper.atInt(px, py);
          final b = paper.atInt(qx, qy);
          final t = b == a ? 0.5 : (threshold - a) / (b - a);
          points.add((x: px + (qx - px) * t, y: py + (qy - py) * t));
        }
        came = way;
        at = next;
      } while (at != start);
      if (points.length > 8) out.add(_Contour(points, atEdge));
    }
  }
  return out;
}

/// Counter-clockwise on the sheet is positive.
double _area(List<Pt> points) {
  var sum = 0.0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i], b = points[(i + 1) % points.length];
    sum += b.x * a.y - a.x * b.y;
  }
  return sum / 2;
}

bool _inside(Pt p, List<Pt> loop) {
  var inside = false;
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    if (a.y > p.y != b.y > p.y &&
        p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y)) {
      inside = !inside;
    }
  }
  return inside;
}

/// The points of an outline to a small part of a pixel, on the sheet, moved
/// to where the part's own edge is.
List<Pt> _measure(_Paper paper, List<Pt> contour, double thickness) {
  final flat = paper.flat;
  final n = contour.length;
  final reach = 4.0;
  // Every few pixels, or thousands of points say the same.
  final step = math.max(1, n ~/ 4000);
  final camera = flat.camera.place;
  // Each point where the photo has it, and how much its side faces away from
  // the lens: 1 altogether, -1 towards it.
  final seen = <(Pt, double)>[];
  for (var i = 0; i < n; i += step) {
    // Which way is out, from a few points to either side.
    var ax = 0.0, ay = 0.0, bx = 0.0, by = 0.0;
    final span = math.min(4, n ~/ 6);
    for (var k = 1; k <= span; k++) {
      final a = contour[(i - k + n) % n], b = contour[(i + k) % n];
      ax += a.x;
      ay += a.y;
      bx += b.x;
      by += b.y;
    }
    var tx = bx - ax, ty = by - ay;
    final l = math.sqrt(tx * tx + ty * ty);
    if (l == 0) continue;
    tx /= l;
    ty /= l;
    // The part is on the left with y up, so out is this with y down.
    final nx = -ty, ny = tx;
    final c = contour[i];
    final at = edgeAlong(flat.image, c.x, c.y, nx, ny, reach, least: 0.15);
    final off = at == null || at.abs() > 2 ? 0.0 : at;
    final p = flat.toSheet(c.x + nx * off, c.y + ny * off);
    final dx = p.x - camera.x, dy = p.y - camera.y;
    final d = math.sqrt(dx * dx + dy * dy);
    seen.add((p, d == 0 ? 0 : (dx * nx - dy * ny) / d));
  }
  if (thickness <= 0) return [for (final (p, _) in seen) p];

  // Sides that face away from the lens hide behind the part's top edge, so
  // that is what was seen. Of those that face it, all of the side was, down
  // to the sheet. Where a side runs straight away from the lens it makes no
  // difference, so those go with the ones before.
  final m = seen.length;
  var top = seen.any((s) => s.$2 > 0.1);
  for (final (_, away) in seen) {
    if (away.abs() > 0.1) top = away > 0;
  }
  final tops = <bool>[
    for (final (_, away) in seen) away.abs() > 0.1 ? top = away > 0 : top,
  ];
  final by = (camera.z - thickness) / camera.z;
  double shift(Pt p) => distance(p, (x: camera.x, y: camera.y)) * (1 - by);
  // Between the two, an upright edge of the part was seen, which is no part
  // of its outline.
  final skip = List.filled(m, false);
  for (var i = 0; i < m; i++) {
    if (tops[i] == tops[(i + 1) % m]) continue;
    for (final (start, way) in [(i, -1), (i + 1, 1)]) {
      var gone = 0.0;
      for (var k = 0; k < m; k++) {
        final j = (start + way * k + m * 2) % m;
        final (p, away) = seen[j];
        if (away.abs() > 0.25 || gone > shift(p) * 1.1) break;
        skip[j] = true;
        gone += distance(p, seen[(j + way + m) % m].$1);
      }
    }
  }
  final out = [
    for (final (i, (p, _)) in seen.indexed)
      if (!skip[i])
        tops[i]
            ? (
                x: camera.x + (p.x - camera.x) * by,
                y: camera.y + (p.y - camera.y) * by,
              )
            : p,
  ];
  return out.length < 8 ? [for (final (p, _) in seen) p] : out;
}
