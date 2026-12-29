import 'dart:math' as math;
import 'dart:typed_data';

import 'outline_fit.dart';
import 'photo.dart';
import 'solve.dart';

/// How [traceStrokes] reads a drawing.
class StrokeOptions {
  const StrokeOptions({
    this.threshold,
    this.smallest,
    this.wobble = 0,
    this.margin = 1,
    this.square = true,
  });

  /// How dark counts as ink, from 0 to 1 of the paper's brightness; null
  /// finds it from the picture.
  final double? threshold;

  /// Marks no larger than this many pixels either way, such as letters, are
  /// kept apart; null takes 1.6 percent of the picture's diagonal, about
  /// 6 mm on A4.
  final double? smallest;

  /// How far lines meant to be straight stray, pixels: 0 for one drawn with
  /// a ruler or printed, more for a sketch by hand.
  final double wobble;

  /// How far in from the picture's sides to begin, pixels.
  final int margin;

  /// Whether to turn the drawing so that most lines run along X and Y, and
  /// make those that nearly do so exact.
  final bool square;
}

/// A line, arc or circle of a drawing.
class Stroke {
  const Stroke(
    this.from,
    this.to, {
    this.bulge = 0,
    this.circle,
    this.dashed = false,
  });

  final Pt from, to;

  /// The tangent of a quarter of the arc's angle, positive when it turns
  /// counter-clockwise; 0 for a line.
  final double bulge;

  /// Set when it goes all the way round.
  final ({Pt center, double radius})? circle;

  /// Drawn with gaps: a hidden line or a centre line.
  final bool dashed;
}

/// The strokes of a drawing on paper, in the picture's pixels with Y up from
/// its lower left.
class StrokeTrace {
  const StrokeTrace(
    this.strokes,
    this.marks,
    this.threshold,
    this.width,
    this.angle,
    this.height,
  );

  final List<Stroke> strokes;

  /// Letters, dots and other marks too small to say more about: the middles
  /// of their lines, point by point.
  final List<List<Pt>> marks;
  final double threshold;

  /// How wide the lines are drawn, usually.
  final double width;

  /// How far all of it was turned about 0, 0 to stand upright.
  final double angle;

  /// The picture's, pixels.
  final int height;

  /// Where a point of the strokes is in the picture, Y down.
  Pt back(Pt p) => (
    x: p.x * math.cos(angle) + p.y * math.sin(angle),
    y: height - 1 + p.x * math.sin(angle) - p.y * math.cos(angle),
  );
}

/// Finds the lines, arcs and circles of a drawing on paper, along the middle
/// of what is drawn.
StrokeTrace traceStrokes(
  Photo picture, [
  StrokeOptions options = const StrokeOptions(),
]) {
  final ink = _Ink(picture, options.threshold, math.max(1, options.margin));
  final diagonal = math.sqrt(
    picture.width * picture.width + picture.height * picture.height,
  );
  final smallest = options.smallest ?? diagonal * 0.016;
  final graph = _Graph(ink, smallest);
  final tolerance = math.max(options.wobble, math.max(0.8, ink.width * 0.3));
  final joined = _Joined(ink, graph, tolerance);
  final h = picture.height - 1.0;
  Pt up(Pt p) => (x: p.x, y: h - p.y);
  final angle = options.square ? joined.level() : 0.0;
  final c = math.cos(angle), s = math.sin(angle);
  Pt turned(Pt p) => (x: p.x * c - p.y * s, y: p.x * s + p.y * c);
  final marks = [
    for (final m in graph.marks) [for (final p in m) turned(up(p))],
  ];
  final strokes = _dashes(
    joined.finish(up, turned),
    marks,
    ink.width,
    diagonal,
    options.square,
  );
  return StrokeTrace(
    strokes,
    marks,
    ink.threshold,
    ink.width,
    angle,
    picture.height,
  );
}

/// Makes one dashed line of dashes in a row. Takes those that were small
/// marks out of [marks].
List<Stroke> _dashes(
  List<Stroke> strokes,
  List<List<Pt>> marks,
  double width,
  double diagonal,
  bool square,
) {
  final all = <_Dash>[
    for (final s in strokes)
      if (s.circle == null &&
          s.bulge == 0 &&
          distance(s.from, s.to) < diagonal * 0.06)
        _Dash(s.from, s.to, s, null),
    for (final m in marks)
      if (distance(m.first, m.last) > width * 1.5 &&
          m.every((p) => _offLine(p, m.first, m.last) < width * 0.5))
        _Dash(m.first, m.last, null, m),
  ]..sort((a, b) => b.long.compareTo(a.long));
  final out = <Stroke>[];
  final gone = <Object>{};
  for (final start in all) {
    if (start.used) continue;
    final row = [start];
    // On from either end for as long as there is another dash.
    for (final ahead in [true, false]) {
      while (true) {
        final end = ahead ? row.last.b : row.first.a;
        final from = ahead ? row.first.a : row.last.b;
        final dx = end.x - from.x, dy = end.y - from.y;
        final long = math.sqrt(dx * dx + dy * dy);
        _Dash? next;
        var nearest = math.max(start.long * 0.8, width * 3);
        for (final o in all) {
          if (o.used || row.contains(o)) continue;
          final near = distance(o.a, end) < distance(o.b, end) ? o.a : o.b;
          final gap = distance(near, end);
          if (gap >= nearest || gap < width * 0.8) continue;
          final far = near == o.a ? o.b : o.a;
          double side(Pt p) =>
              ((p.x - end.x) * dy - (p.y - end.y) * dx).abs() / long;
          double on(Pt p) => ((p.x - end.x) * dx + (p.y - end.y) * dy) / long;
          if (on(near) <= 0 || on(far) <= on(near)) continue;
          if (side(near) > width * 0.5 || side(far) > width * 0.7) continue;
          nearest = gap;
          next = (near == o.a) == ahead ? o : _Dash(o.b, o.a, o.stroke, o.mark);
          next.same = o;
        }
        if (next == null) break;
        ahead ? row.add(next) : row.insert(0, next);
        next.same.used = true;
      }
    }
    if (row.length < 3) {
      for (final d in row) {
        d.same.used = false;
      }
      continue;
    }
    start.used = true;
    for (final d in row) {
      gone.add(d.stroke ?? d.mark!);
    }
    final fit = fitLine([
      for (final d in row) ...[d.a, d.b],
    ]);
    var (dx, dy) = (fit.dx, fit.dy);
    if (square) {
      if (dx.abs() < 0.012) (dx, dy) = (0, 1);
      if (dy.abs() < 0.012) (dx, dy) = (1, 0);
    }
    final line = StrokePiece(const [], (on: fit.on, dx: dx, dy: dy), null);
    out.add(
      Stroke(line.nearest(row.first.a), line.nearest(row.last.b), dashed: true),
    );
  }
  marks.removeWhere(gone.contains);
  return [
    for (final s in strokes)
      if (!gone.contains(s)) s,
    ...out,
  ];
}

double _offLine(Pt p, Pt a, Pt b) =>
    ((b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)).abs() /
    math.max(distance(a, b), 1e-9);

class _Dash {
  _Dash(this.a, this.b, this.stroke, this.mark);
  final Pt a, b;

  /// What it was found as, one or the other.
  final Stroke? stroke;
  final List<Pt>? mark;
  late final double long = distance(a, b);
  bool used = false;

  /// This one as it was listed, when it is turned round.
  late _Dash same = this;
}

/// Which pixels are ink.
class _Ink {
  _Ink(this.photo, double? given, int margin) {
    final w = photo.width, h = photo.height;
    // The paper's brightness round each place, by blocks.
    block = math.max(8, math.max(w, h) ~/ 50);
    across = (w / block).ceil();
    down = (h / block).ceil();
    final levels = Float64List(across * down);
    for (var by = 0; by < down; by++) {
      for (var bx = 0; bx < across; bx++) {
        final some = <int>[];
        final step = math.max(1, block ~/ 12);
        for (var y = by * block; y < math.min(h, (by + 1) * block); y += step) {
          for (
            var x = bx * block;
            x < math.min(w, (bx + 1) * block);
            x += step
          ) {
            some.add(photo.light[y * w + x]);
          }
        }
        some.sort();
        levels[by * across + bx] = math.max(
          1,
          some[(some.length * 0.7).floor()].toDouble(),
        );
      }
    }
    // A block that is mostly ink goes by its neighbours.
    paper = Float64List(across * down);
    for (var by = 0; by < down; by++) {
      for (var bx = 0; bx < across; bx++) {
        final near = <double>[
          for (
            var y = math.max(0, by - 1);
            y <= math.min(down - 1, by + 1);
            y++
          )
            for (
              var x = math.max(0, bx - 1);
              x <= math.min(across - 1, bx + 1);
              x++
            )
              levels[y * across + x],
        ]..sort();
        paper[by * across + bx] = math.max(
          levels[by * across + bx],
          near[near.length ~/ 2],
        );
      }
    }
    final rel = share = Float32List(w * h);
    final light = photo.light;
    final invBlock = 1.0 / block;
    final maxAcross = across - 1.0;
    final maxIx = math.max(0, across - 2);
    final lastAcross = across - 1;
    final maxDown = down - 1.0;
    final maxIy = math.max(0, down - 2);
    final lastDown = down - 1;
    final ixTbl = Int32List(w);
    final jxTbl = Int32List(w);
    final txTbl = Float64List(w);
    for (var x = 0; x < w; x++) {
      var fx = (x + 0.5) * invBlock - 0.5;
      if (fx < 0.0) {
        fx = 0.0;
      } else if (fx > maxAcross) {
        fx = maxAcross;
      }
      var ix = fx.toInt();
      if (ix > maxIx) ix = maxIx;
      final jx = ix + 1 < lastAcross ? ix + 1 : lastAcross;
      ixTbl[x] = ix;
      jxTbl[x] = jx;
      txTbl[x] = fx - ix;
    }
    for (var y = 0; y < h; y++) {
      var fy = (y + 0.5) * invBlock - 0.5;
      if (fy < 0.0) {
        fy = 0.0;
      } else if (fy > maxDown) {
        fy = maxDown;
      }
      var iy = fy.toInt();
      if (iy > maxIy) iy = maxIy;
      final jy = iy + 1 < lastDown ? iy + 1 : lastDown;
      final ty = fy - iy;
      final ty1 = 1.0 - ty;
      final r0 = iy * across;
      final r1 = jy * across;
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final ix = ixTbl[x], jx = jxTbl[x];
        final tx = txTbl[x], tx1 = 1.0 - tx;
        final b =
            (paper[r0 + ix] * tx1 + paper[r0 + jx] * tx) * ty1 +
            (paper[r1 + ix] * tx1 + paper[r1 + jx] * tx) * ty;
        rel[row + x] = light[row + x] / b;
      }
    }
    threshold = given ?? _split();
    mask = Uint8List(w * h);
    final thresh = threshold;
    for (var i = 0; i < mask.length; i++) {
      if (rel[i] < thresh) mask[i] = 1;
    }
    // Nothing on the outermost pixels, so that all of it has neighbours.
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (y >= margin && y < h - margin && x == margin) x = w - margin;
        mask[y * w + x] = 0;
      }
    }
    _fillPinholes();
    _measureDepth();
  }

  final Photo photo;
  late final int block, across, down;
  late final Float64List paper;

  /// Each pixel's brightness as a share of the paper's.
  late final Float32List share;
  late final double threshold;
  late final Uint8List mask;

  /// How deep in the ink each pixel is: about 1 at the edge.
  late final Float32List depth;

  /// How wide most lines are.
  double width = 2;

  /// Halfway from the paper to the darkest of the ink.
  double _split() {
    final counts = Int32List(256);
    final sh = share;
    for (var i = 0; i < sh.length; i++) {
      var idx = (sh[i] * 200).toInt();
      if (idx < 0) {
        idx = 0;
      } else if (idx > 255) {
        idx = 255;
      }
      counts[idx]++;
    }
    var left = sh.length * 0.003, i = 0;
    while (i < 255 && (left -= counts[i]) > 0) {
      i++;
    }
    return ((1 + i / 200) / 2).clamp(0.3, 0.85);
  }

  double dark(double x, double y) {
    final w = photo.width, h = photo.height;
    final maxX = w - 1.001, maxY = h - 1.001;
    final cx = x < 0.0 ? 0.0 : (x > maxX ? maxX : x);
    final cy = y < 0.0 ? 0.0 : (y > maxY ? maxY : y);
    final ix = cx.toInt(), iy = cy.toInt();
    final fx = cx - ix, fy = cy - iy, fx1 = 1.0 - fx;
    final i = iy * w + ix;
    final sh = share;
    final v =
        (sh[i] * fx1 + sh[i + 1] * fx) * (1.0 - fy) +
        (sh[i + w] * fx1 + sh[i + w + 1] * fx) * fy;
    return v < 1.0 ? 1.0 - v : 0.0;
  }

  /// Specks of paper in the ink would each become a loop.
  void _fillPinholes() {
    final w = photo.width;
    final m = mask;
    final len = m.length;
    final seen = Uint8List(len);
    const most = 12;
    final end = len - w;
    for (var i = w; i < end; i++) {
      // The first pixel of a hole has ink to its left and above it.
      if (m[i] != 0 || m[i - 1] == 0 || m[i - w] == 0 || seen[i] != 0) continue;
      final hole = [i];
      seen[i] = 1;
      var closed = true;
      for (var k = 0; k < hole.length; k++) {
        if (hole.length > most) {
          closed = false;
          break;
        }
        final cur = hole[k];
        if (cur > 0 && m[cur - 1] == 0 && seen[cur - 1] == 0) {
          seen[cur - 1] = 1;
          hole.add(cur - 1);
        }
        if (cur + 1 < len && m[cur + 1] == 0 && seen[cur + 1] == 0) {
          seen[cur + 1] = 1;
          hole.add(cur + 1);
        }
        if (cur >= w && m[cur - w] == 0 && seen[cur - w] == 0) {
          seen[cur - w] = 1;
          hole.add(cur - w);
        }
        if (cur + w < len && m[cur + w] == 0 && seen[cur + w] == 0) {
          seen[cur + w] = 1;
          hole.add(cur + w);
        }
      }
      if (closed) {
        for (final j in hole) {
          m[j] = 1;
        }
      } else {
        for (final j in hole) {
          seen[j] = 0;
        }
      }
    }
  }

  void _measureDepth() {
    final w = photo.width;
    final m = mask;
    final len = m.length;
    final d = depth = Float32List(len);
    const s2 = math.sqrt2;
    for (var i = 0; i < len; i++) {
      if (m[i] == 0) continue;
      var best = d[i - 1] + 1.0;
      var v = d[i - w] + 1.0;
      if (v < best) best = v;
      v = d[i - w - 1] + s2;
      if (v < best) best = v;
      v = d[i - w + 1] + s2;
      if (v < best) best = v;
      d[i] = best;
    }
    for (var i = len - 1; i >= 0; i--) {
      if (m[i] == 0) continue;
      var best = d[i];
      var v = d[i + 1] + 1.0;
      if (v < best) best = v;
      v = d[i + w] + 1.0;
      if (v < best) best = v;
      v = d[i + w + 1] + s2;
      if (v < best) best = v;
      v = d[i + w - 1] + s2;
      if (v < best) best = v;
      d[i] = best;
    }
  }
}

/// Lines one pixel wide between the places where they end or meet.
class _Graph {
  _Graph(this.ink, double smallest) {
    final w = ink.photo.width;
    _dropMarks(w, smallest);
    _follow(w);
    _prune();
    for (final m in _small) {
      marks.addAll(_plain(m, w));
    }
  }

  final _Ink ink;
  final marks = <List<Pt>>[];
  final _small = <List<int>>[];

  /// Where lines end or meet.
  final nodes = <Pt>[];
  final chains = <_Chain>[];

  static List<int> _round(int w) => [
    -w, -w + 1, 1, w + 1, w, w - 1, -1, -w - 1, //
  ];

  /// Takes ink off the sides until what is left is one pixel wide
  /// (Zhang and Suen, 1984).
  static void _thin(Uint8List mask, List<int> pixels, int w) {
    var leftLen = pixels.length;
    if (leftLen == 0) return;
    var left = Int32List(leftLen);
    for (var k = 0; k < leftLen; k++) {
      left[k] = pixels[k];
    }
    var nextLeft = Int32List(leftLen);
    final off = Int32List(leftLen);
    final w1 = w - 1, w2 = w + 1;
    var changed = true;
    while (changed) {
      changed = false;
      for (var pass = 0; pass < 2; pass++) {
        final second = pass == 1;
        var offLen = 0;
        for (var k = 0; k < leftLen; k++) {
          final i = left[k];
          final p0 = mask[i - w];
          final p2 = mask[i + 1];
          final p4 = mask[i + w];
          final p6 = mask[i - 1];
          if (second
              ? (p0 * p2 * p6 != 0 || p0 * p4 * p6 != 0)
              : (p0 * p2 * p4 != 0 || p2 * p4 * p6 != 0)) {
            continue;
          }
          final p1 = mask[i - w1];
          final p3 = mask[i + w2];
          final p5 = mask[i + w1];
          final p7 = mask[i - w2];
          final n = p0 + p1 + p2 + p3 + p4 + p5 + p6 + p7;
          if (n < 2 || n > 6) continue;
          var turns = 0;
          if (p0 == 0 && p1 != 0) turns++;
          if (p1 == 0 && p2 != 0) turns++;
          if (p2 == 0 && p3 != 0) turns++;
          if (p3 == 0 && p4 != 0) turns++;
          if (p4 == 0 && p5 != 0) turns++;
          if (p5 == 0 && p6 != 0) turns++;
          if (p6 == 0 && p7 != 0) turns++;
          if (p7 == 0 && p0 != 0) turns++;
          if (turns == 1) {
            off[offLen++] = i;
          }
        }
        if (offLen > 0) {
          for (var k = 0; k < offLen; k++) {
            mask[off[k]] = 0;
          }
          changed = true;
          var nextLen = 0;
          for (var k = 0; k < leftLen; k++) {
            final i = left[k];
            if (mask[i] != 0) nextLeft[nextLen++] = i;
          }
          final tmp = left;
          left = nextLeft;
          nextLeft = tmp;
          leftLen = nextLen;
        }
      }
    }
  }

  late final Uint8List _bones;

  /// Thins the ink, and sets small marks apart.
  void _dropMarks(int w, double smallest) {
    final mask = _bones = Uint8List.fromList(ink.mask);
    final len = mask.length;
    final seen = Uint8List(len);
    final round = _round(w);
    final large = <List<int>>[];
    for (var i = 0; i < len; i++) {
      if (mask[i] == 0 || seen[i] != 0) continue;
      final all = [i];
      seen[i] = 1;
      var x0 = w, x1 = 0, y0 = len, y1 = 0;
      for (var k = 0; k < all.length; k++) {
        final at = all[k];
        final y = at ~/ w;
        final x = at - y * w;
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
        for (var r = 0; r < 8; r++) {
          final nb = at + round[r];
          if (mask[nb] != 0 && seen[nb] == 0) {
            seen[nb] = 1;
            all.add(nb);
          }
        }
      }
      if (math.max(x1 - x0, y1 - y0) < smallest) {
        _small.add(all);
      } else {
        large.add(all);
      }
    }
    final widths = <double>[];
    for (final all in large) {
      _thin(mask, all, w);
      for (final i in all) {
        if (mask[i] != 0) widths.add(2 * ink.depth[i] - 1);
      }
    }
    if (widths.isNotEmpty) {
      widths.sort();
      ink.width = math.max(1.5, widths[widths.length ~/ 2]);
    }
    final least = ink.width * ink.width;
    _small.removeWhere((all) {
      _thin(mask, all, w);
      final speck = all.length < least;
      if (speck) {
        for (final i in all) {
          mask[i] = 0;
        }
      }
      return speck;
    });
  }

  /// The pixels a line goes on to from [i]. Not aslant where it can go round
  /// by the side.
  static List<int> _next(Uint8List mask, int i, int w) {
    final out = <int>[];
    final u = mask[i - w];
    final r = mask[i + 1];
    final d = mask[i + w];
    final l = mask[i - 1];
    if (u != 0) out.add(i - w);
    if (r != 0) out.add(i + 1);
    if (d != 0) out.add(i + w);
    if (l != 0) out.add(i - 1);
    if (r == 0 && u == 0 && mask[i + 1 - w] != 0) out.add(i + 1 - w);
    if (r == 0 && d == 0 && mask[i + 1 + w] != 0) out.add(i + 1 + w);
    if (l == 0 && d == 0 && mask[i - 1 + w] != 0) out.add(i - 1 + w);
    if (l == 0 && u == 0 && mask[i - 1 - w] != 0) out.add(i - 1 - w);
    return out;
  }

  static Pt _at(int i, int w) =>
      (x: (i % w).toDouble(), y: (i ~/ w).toDouble());

  void _follow(int w) {
    final mask = Uint8List.fromList(_bones);
    for (final m in _small) {
      for (final i in m) {
        mask[i] = 0;
      }
    }
    final node = <int, int>{};
    final pixels = [
      for (var i = 0; i < mask.length; i++)
        if (mask[i] != 0) i,
    ];
    final ways = {for (final i in pixels) i: _next(mask, i, w)};
    for (final i in pixels) {
      if (ways[i]!.length == 2 || node.containsKey(i)) continue;
      // Places where lines meet can be a few pixels side by side.
      final all = [i];
      node[i] = nodes.length;
      if (ways[i]!.length > 2) {
        for (var k = 0; k < all.length; k++) {
          for (final j in ways[all[k]]!) {
            if (ways[j]!.length > 2 && !node.containsKey(j)) {
              node[j] = nodes.length;
              all.add(j);
            }
          }
        }
      }
      nodes.add(_middle([for (final j in all) _at(j, w)]));
    }
    final used = <(int, int)>{};
    void walk(int from, int first) {
      final run = [from, first];
      while (true) {
        final at = run.last;
        if (run.length > 2 && at == run.first) break;
        if (node.containsKey(at)) break;
        final on = ways[at]!.where((j) => j != run[run.length - 2]);
        if (on.isEmpty) break;
        run.add(on.first);
      }
      used
        ..add((run.first, run[1]))
        ..add((run.last, run[run.length - 2]));
      for (final i in run) {
        seen.add(i);
      }
      chains.add(
        _Chain(
          [for (final i in run) _at(i, w)],
          node[run.first],
          node[run.last],
        ),
      );
    }

    for (final i in node.keys.toList()) {
      seen.add(i);
      for (final j in ways[i]!) {
        if (node[j] == node[i] || used.contains((i, j))) continue;
        walk(i, j);
      }
    }
    // What is left goes round without meeting anything.
    for (final i in pixels) {
      if (seen.contains(i) || ways[i]!.isEmpty) continue;
      walk(i, ways[i]!.first);
    }
  }

  final seen = <int>{};

  static Pt _middle(List<Pt> all) => (
    x: all.fold(0.0, (s, p) => s + p.x) / all.length,
    y: all.fold(0.0, (s, p) => s + p.y) / all.length,
  );

  /// Drops the short ends that thinning leaves at the sides of thick lines,
  /// and makes one of places a line's width apart where lines meet.
  void _prune() {
    final w = ink.photo.width;
    double deep(Pt p) => ink.depth[p.y.round() * w + p.x.round()];
    for (var round = 0; round < 3; round++) {
      final ends = List.filled(nodes.length, 0);
      for (final c in chains) {
        if (c.a case final a?) ends[a]++;
        if (c.b case final b?) ends[b]++;
      }
      chains.removeWhere((c) {
        final a = c.a, b = c.b;
        if (a == null || b == null) return false;
        final open = ends[a] == 1 ? b : (ends[b] == 1 ? a : -1);
        if (open < 0 || ends[open] < 3) return false;
        final short = c.length < math.max(ink.width, deep(nodes[open]) * 1.6);
        if (short) ends[open]--;
        return short;
      });
      final short = [
        for (final c in chains)
          if (c.a != null &&
              c.b != null &&
              c.a != c.b &&
              ends[c.a!] > 2 &&
              ends[c.b!] > 2 &&
              c.length < ink.width * 1.6)
            c,
      ];
      for (final c in short) {
        final a = c.a!, b = c.b!;
        if (a == b) continue;
        nodes[a] = _middle([nodes[a], nodes[b]]);
        for (final o in chains) {
          if (o.a == b) o.a = a;
          if (o.b == b) o.b = a;
        }
      }
      chains.removeWhere(short.contains);
      if (short.isEmpty) break;
    }
  }

  /// The lines of a small mark, not measured any closer.
  List<List<Pt>> _plain(List<int> all, int w) {
    final left = {
      for (final i in all)
        if (_bones[i] != 0) i,
    };
    final out = <List<Pt>>[];
    while (left.isNotEmpty) {
      var at = left.firstWhere(
        (i) => _next(_bones, i, w).where(left.contains).length == 1,
        orElse: () => left.first,
      );
      final run = [at];
      left.remove(at);
      while (true) {
        final on = _next(_bones, at, w);
        final next = on.where(left.contains);
        if (next.isEmpty) {
          // Back to where the mark was joined already.
          for (final j in on) {
            if (_bones[j] != 0 && run.length > 2 && j != run[run.length - 2]) {
              run.add(j);
              break;
            }
          }
          break;
        }
        at = next.first;
        left.remove(at);
        run.add(at);
      }
      final points = _simple([for (final i in run) _at(i, w)], 0.7);
      if (points.length > 1) out.add(points);
    }
    return out;
  }

  static List<Pt> _simple(List<Pt> p, double near) {
    if (p.length < 3) return p;
    final a = p.first, b = p.last;
    final long = distance(a, b);
    var best = 0, most = near;
    for (var i = 1; i < p.length - 1; i++) {
      final d = long < 1e-9
          ? distance(p[i], a)
          : ((b.x - a.x) * (p[i].y - a.y) - (b.y - a.y) * (p[i].x - a.x))
                    .abs() /
                long;
      if (d > most) (best, most) = (i, d);
    }
    if (best == 0) return [a, b];
    return [
      ..._simple(p.sublist(0, best + 1), near).take(p.length),
      ..._simple(p.sublist(best), near).skip(1),
    ];
  }
}

class _Chain {
  _Chain(this.points, this.a, this.b);
  final List<Pt> points;

  /// The nodes at its ends; null for one that goes round.
  int? a, b;

  late final double length = () {
    var sum = 0.0;
    for (var i = 1; i < points.length; i++) {
      sum += distance(points[i - 1], points[i]);
    }
    return sum;
  }();
}

/// A line or arc and the joints at its ends.
class _Part {
  _Part(this.piece, this.a, this.b);
  StrokePiece piece;
  int a, b;

  /// Set for a line made to run exactly this way, X right and Y down.
  double? way;
}

/// Lines and arcs from the graph, joined where they run on past others.
class _Joined {
  _Joined(this.ink, this.graph, this.tolerance) {
    joints.addAll(graph.nodes);
    for (final c in graph.chains) {
      _fit(c);
    }
    _runOn();
  }

  final _Ink ink;
  final _Graph graph;
  final double tolerance;

  /// Where parts end; the graph's nodes come first.
  final joints = <Pt>[];
  final parts = <_Part>[];
  final circles = <({Pt center, double radius})>[];

  late final options = OutlineFitOptions(tolerance: tolerance, blur: ink.width);

  /// The middle of the ink across the line at each point.
  List<Pt> _measured(_Chain c) {
    final p = c.points, n = p.length;
    final round = c.a == null;
    final reach = math.max(3, ink.width.ceil() + 1);
    final out = <Pt>[];
    // Where lines meet, the middle of the ink isn't the middle of either.
    final near = c.length < ink.width * 5 ? ink.width * 0.6 : ink.width * 1.2;
    final near2 = near * near;
    final width2 = ink.width * ink.width;
    final w = ink.photo.width, h = ink.photo.height;
    final maxX = w - 1.001, maxY = h - 1.001;
    final sh = ink.share;
    final cut = (1.0 - ink.threshold) * 0.3;
    final side = ink.width * 0.5 + 2.0;
    final ja = round ? null : joints[c.a!];
    final jb = round ? null : joints[c.b!];
    for (var i = 0; i < n; i++) {
      final pi = p[i];
      if (!round && n > 4) {
        final dax = pi.x - ja!.x, day = pi.y - ja.y;
        final dbx = pi.x - jb!.x, dby = pi.y - jb.y;
        if (dax * dax + day * day < near2 || dbx * dbx + dby * dby < near2) {
          continue;
        }
      }
      final q = p[round ? (i - reach + n) % n : math.max(0, i - reach)];
      final r = p[round ? (i + reach) % n : math.min(n - 1, i + reach)];
      final dx = r.x - q.x, dy = r.y - q.y;
      final long = math.sqrt(dx * dx + dy * dy);
      if (long < 1e-9) continue;
      final invLong = 1.0 / long;
      final nx = -dy * invLong, ny = dx * invLong;
      var ax = pi.x, ay = pi.y;
      for (var k = 0; k < 2; k++) {
        var sum = 0.0, moment = 0.0;
        for (var t = -side; t <= side; t += 0.5) {
          final px = ax + nx * t, py = ay + ny * t;
          final cx = px < 0.0 ? 0.0 : (px > maxX ? maxX : px);
          final cy = py < 0.0 ? 0.0 : (py > maxY ? maxY : py);
          final ix = cx.toInt(), iy = cy.toInt();
          final fx = cx - ix, fy = cy - iy, fx1 = 1.0 - fx;
          final idx = iy * w + ix;
          final v =
              (sh[idx] * fx1 + sh[idx + 1] * fx) * (1.0 - fy) +
              (sh[idx + w] * fx1 + sh[idx + w + 1] * fx) * fy;
          // The paper's own grain says nothing.
          final dark = v < 1.0 ? 1.0 - v : 0.0;
          final d = dark - cut;
          if (d > 0.0) {
            sum += d;
            moment += d * t;
          }
        }
        if (sum > 0) {
          final t = moment / sum;
          ax += nx * t;
          ay += ny * t;
        }
      }
      final ox = ax - pi.x, oy = ay - pi.y;
      if (ox * ox + oy * oy < width2) out.add((x: ax, y: ay));
    }
    return out;
  }

  void _fit(_Chain c) {
    var points = _measured(c);
    if (points.length < 2) {
      if (c.a == null || c.a == c.b) return;
      points = [joints[c.a!], joints[c.b!]];
    }
    if (c.a == null || c.a == c.b) {
      final circle = fitCircle(points);
      if (circle != null &&
          points.where((p) {
                return (distance(p, circle.center) - circle.radius).abs() <
                    tolerance;
              }).length >
              points.length * 0.95) {
        circles.add(circle);
        return;
      }
    }
    final pieces = c.a == null
        ? fitLoop(points, options)
        : fitStroke(points, options);
    if (pieces.isEmpty) return;
    // Ink that others add where lines meet bends the very end.
    bool hook(StrokePiece p) =>
        pieces.length > 1 &&
        distance(p.points.first, p.points.last) < ink.width * 2;
    if (c.a != null) {
      if (hook(pieces.first) && _meets(c.a!)) pieces.removeAt(0);
      if (hook(pieces.last) && _meets(c.b!)) pieces.removeLast();
    }
    final first = c.a ?? joints.length;
    if (c.a == null) joints.add(pieces.first.points.first);
    var from = first;
    for (final (i, p) in pieces.indexed) {
      final int to;
      if (i == pieces.length - 1) {
        to = c.b ?? first;
      } else {
        to = joints.length;
        joints.add(p.points.last);
      }
      parts.add(_Part(_trimmed(p), from, to));
      from = to;
    }
  }

  /// [p] without the points near its ends, which a corner may round off.
  StrokePiece _trimmed(StrokePiece p) {
    final all = p.points;
    if (distance(all.first, all.last) < ink.width * 5) return p;
    final some = [
      for (final q in all)
        if (distance(q, all.first) > ink.width &&
            distance(q, all.last) > ink.width)
          q,
    ];
    return some.length < 5 ? p : StrokePiece(some, p.line, p.circle);
  }

  late final _ends = () {
    final out = List.filled(graph.nodes.length, 0);
    for (final c in graph.chains) {
      if (c.a case final a?) out[a]++;
      if (c.b case final b?) out[b]++;
    }
    return out;
  }();

  bool _meets(int node) => _ends[node] > 2;

  /// Makes one of two pieces that run on through a joint.
  void _runOn() {
    final at = <int, List<_Part>>{};
    void put(_Part p) {
      (at[p.a] ??= []).add(p);
      if (p.b != p.a) (at[p.b] ??= []).add(p);
    }

    parts.forEach(put);
    for (final j in at.keys.toList()) {
      while (true) {
        final here = at[j]!;
        (double, _Part, _Part, StrokePiece)? best;
        for (var i = 0; i < here.length; i++) {
          for (var k = i + 1; k < here.length; k++) {
            final a = here[i], b = here[k];
            if (a.a == a.b || b.a == b.b) continue;
            final one = _asOne(a, b, j);
            if (one == null) continue;
            if (best == null || one.$1 < best.$1) {
              best = (one.$1, a, b, one.$2);
            }
          }
        }
        if (best == null) break;
        final (_, a, b, piece) = best;
        final from = a.a == j ? a.b : a.a, to = b.a == j ? b.b : b.a;
        for (final p in [a, b]) {
          parts.remove(p);
          at[p.a]!.remove(p);
          at[p.b]!.remove(p);
        }
        if (from == to && piece.circle != null) {
          circles.add(piece.circle!);
          continue;
        }
        final p = _Part(piece, from, to);
        parts.add(p);
        put(p);
      }
    }
  }

  (double, StrokePiece)? _asOne(_Part a, _Part b, int j) {
    final p = a.b == j ? a.piece.points : a.piece.points.reversed.toList();
    final q = b.a == j ? b.piece.points : b.piece.points.reversed.toList();
    final all = [...p, ...q];
    final StrokePiece piece;
    if (a.piece.line != null && b.piece.line != null) {
      final u = a.piece.line!, v = b.piece.line!;
      // On from one another, not back.
      final ahead =
          (p.last.x - p.first.x) * (q.last.x - q.first.x) +
          (p.last.y - p.first.y) * (q.last.y - q.first.y);
      if (ahead <= 0) return null;
      final longs = [distance(p.first, p.last), distance(q.first, q.last)]
        ..sort();
      final bend = (u.dx * v.dy - u.dy * v.dx).abs();
      if (bend > math.max(0.03, 2 * tolerance / longs[0]) &&
          longs[0] > ink.width * 6) {
        return null;
      }
      piece = StrokePiece(all, fitLine(all), null);
    } else if (a.piece.circle != null && b.piece.circle != null) {
      final ra = a.piece.circle!, rb = b.piece.circle!;
      final small = math.min(ra.radius, rb.radius);
      if (distance(ra.center, rb.center) > small * 0.3) return null;
      final c = fitCircle(all);
      if (c == null) return null;
      piece = StrokePiece(all, null, c);
      if (_turn(p, c.center) * _turn(q, c.center) < 0) return null;
    } else {
      return null;
    }
    var worst = 0.0;
    for (final r in all) {
      worst = math.max(worst, piece.off(r));
    }
    return worst < tolerance * 1.3 ? (worst, piece) : null;
  }

  static double _turn(List<Pt> p, Pt c) {
    var sum = 0.0;
    for (var i = 1; i < p.length; i++) {
      final ax = p[i - 1].x - c.x, ay = p[i - 1].y - c.y;
      final bx = p[i].x - c.x, by = p[i].y - c.y;
      sum += math.atan2(ax * by - ay * bx, ax * bx + ay * by);
    }
    return sum;
  }

  /// How far to turn the drawing for most lines to run along X and Y, and
  /// marks the lines that then nearly do.
  double level() {
    final lines = [
      for (final p in parts)
        if (p.piece.line case final l?)
          (
            p,
            math.atan2(l.dy, l.dx),
            distance(p.piece.points.first, p.piece.points.last),
          ),
    ];
    // The angle, within a quarter turn, that most of the length has.
    double apart(double a, double b) {
      final d = (a - b) % (math.pi / 2);
      return d > math.pi / 4 ? d - math.pi / 2 : d;
    }

    var best = 0.0, most = 0.0;
    for (final (_, a, _) in lines) {
      var sum = 0.0;
      for (final (_, b, long) in lines) {
        if (apart(b, a).abs() < 0.01) sum += long;
      }
      if (sum > most) (best, most) = (a, sum);
    }
    if (most == 0) return 0;
    for (var i = 0; i < 3; i++) {
      var sum = 0.0, all = 0.0;
      for (final (_, b, long) in lines) {
        final d = apart(b, best);
        if (d.abs() > 0.01) continue;
        sum += d * long;
        all += long;
      }
      if (all > 0) best += sum / all;
    }
    final turn = apart(best, 0);
    // A drawing that is far off upright is meant to be.
    final base = turn.abs() < 0.15 ? turn : 0.0;
    for (final (p, a, long) in lines) {
      // A short line says less about which way it runs.
      final near = math.max(0.012, math.min(0.08, 1.5 * tolerance / long));
      final d = apart(a, base);
      if (d.abs() < near) p.way = a - d;
      // At 45 degrees as well, but only when it is very near.
      final e = apart(a, base + math.pi / 4);
      if (e.abs() < 0.006) p.way = a - e;
    }
    return base;
  }

  List<Stroke> finish(Pt Function(Pt) up, Pt Function(Pt) turned) {
    for (final p in parts) {
      if (p.way case final way?) {
        final l = p.piece.line!;
        p.piece = StrokePiece(p.piece.points, (
          on: l.on,
          dx: math.cos(way),
          dy: math.sin(way),
        ), null);
      }
    }
    final at = <int, List<StrokePiece>>{};
    final ends = <int, int>{};
    for (final p in parts) {
      for (final j in {p.a, p.b}) {
        (at[j] ??= []).add(p.piece);
      }
      ends[p.a] = (ends[p.a] ?? 0) + 1;
      ends[p.b] = (ends[p.b] ?? 0) + 1;
    }
    // Lines that only pass by hold the ends that meet them.
    for (final j in at.keys) {
      if (j >= graph.nodes.length) continue;
      for (final p in parts) {
        if (p.a == j || p.b == j || at[j]!.contains(p.piece)) continue;
        if (_passes(p.piece, joints[j])) at[j]!.add(p.piece);
      }
      for (final c in circles) {
        final piece = StrokePiece(const [], null, c);
        if (piece.off(joints[j]) < ink.width) at[j]!.add(piece);
      }
    }
    final places = <int, Pt>{};
    for (final MapEntry(key: j, value: pieces) in at.entries) {
      places[j] = pieces.length == 1
          ? _openEnd(pieces.single, joints[j])
          : _meet(pieces, joints[j]);
    }
    for (final p in parts) {
      if (p.piece.circle != null) _touch(p, at, places);
    }
    final out = <Stroke>[];
    Pt done(Pt p) => turned(up(p));
    for (final p in parts) {
      final a = done(places[p.a]!), b = done(places[p.b]!);
      if (p.piece.circle case final c?) {
        final sweep = -_sweep(p, places, c.center);
        out.add(Stroke(a, b, bulge: math.tan(sweep / 4)));
      } else if (distance(a, b) > ink.width / 2) {
        out.add(Stroke(a, b));
      }
    }
    for (final c in circles) {
      final m = done(c.center);
      final a = (x: m.x + c.radius, y: m.y);
      out.add(Stroke(a, a, circle: (center: m, radius: c.radius)));
    }
    return out;
  }

  /// Has an arc that nearly runs on from a line do so exactly. Where the two
  /// meet can't be told from their crossing, which slides far along both.
  void _touch(_Part p, Map<int, List<StrokePiece>> at, Map<int, Pt> places) {
    final c = p.piece.circle!;
    StrokePiece? beside(int j) {
      final here = at[j]!;
      if (p.a == p.b || here.length != 2) return null;
      final o = identical(here[0], p.piece) ? here[1] : here[0];
      if (o.line == null) return null;
      final off = (o.off(c.center) - c.radius).abs();
      return off < math.max(tolerance * 2, c.radius * 0.06) ? o : null;
    }

    // Each as the direction square to it, towards the centre, and how far
    // along that it lies.
    (double, double, double) side(StrokePiece o) {
      final l = o.line!;
      final s =
          (c.center.x - l.on.x) * -l.dy + (c.center.y - l.on.y) * l.dx >= 0
          ? 1
          : -1;
      final nx = -l.dy * s, ny = l.dx * s;
      return (nx, ny, l.on.x * nx + l.on.y * ny);
    }

    final a = beside(p.a), b = beside(p.b);
    if (a == null && b == null) return;
    var center = c.center, radius = c.radius;
    if (a != null && b != null) {
      final (ax, ay, ad) = side(a);
      final (bx, by, bd) = side(b);
      final cross = ax * by - ay * bx;
      if (cross.abs() < 0.05) {
        // The end of a slot.
        if (ax * bx + ay * by > 0) return;
        radius = -(ad + bd) / 2;
        final d = ad + radius - (center.x * ax + center.y * ay);
        center = (x: center.x + ax * d, y: center.y + ay * d);
      } else {
        Pt middle(double r) => (
          x: ((ad + r) * by - (bd + r) * ay) / cross,
          y: ((bd + r) * ax - (ad + r) * bx) / cross,
        );
        double miss(double r) {
          final m = middle(r);
          return p.piece.points.fold(0, (s, q) {
            final off = distance(q, m) - r;
            return s + off * off;
          });
        }

        var low = radius * 0.7, high = radius * 1.4;
        for (var i = 0; i < 60; i++) {
          final u = low + (high - low) / 3, v = high - (high - low) / 3;
          miss(u) < miss(v) ? high = v : low = u;
        }
        radius = (low + high) / 2;
        center = middle(radius);
      }
    } else {
      final (nx, ny, d) = side((a ?? b)!);
      final by = d + radius - (center.x * nx + center.y * ny);
      center = (x: center.x + nx * by, y: center.y + ny * by);
    }
    final piece = StrokePiece(p.piece.points, null, (
      center: center,
      radius: radius,
    ));
    final worst = p.piece.points.fold(0.0, (s, q) => math.max(s, piece.off(q)));
    if (worst > tolerance * 1.5) return;
    for (final (j, o) in [(p.a, a), (p.b, b)]) {
      if (o != null) {
        places[j] = o.nearest(center);
      } else {
        places[j] = piece.nearest(places[j]!);
      }
    }
    p.piece = piece;
  }

  double _sweep(_Part p, Map<int, Pt> places, Pt center) => _turn([
    places[p.a]!,
    ...p.piece.points.skip(1).take(p.piece.points.length - 2),
    places[p.b]!,
  ], center);

  bool _passes(StrokePiece p, Pt j) {
    if (p.off(j) > ink.width) return false;
    final near = ink.width * 3;
    return p.points.any((q) => distance(q, j) < near);
  }

  /// Where an end that meets nothing is. Pens are round, so the ink goes on
  /// past it by half its width.
  Pt _openEnd(StrokePiece p, Pt near) {
    final last = distance(p.points.first, near) < distance(p.points.last, near)
        ? p.points.first
        : p.points.last;
    var at = p.nearest(near);
    final from = p.nearest(last);
    final Pt way;
    if (p.line case final l?) {
      final inner = p.points[p.points.length ~/ 2];
      final ahead = (near.x - inner.x) * l.dx + (near.y - inner.y) * l.dy >= 0
          ? 1
          : -1;
      way = (x: l.dx * ahead, y: l.dy * ahead);
    } else {
      final d = distance(from, at);
      if (d < 0.5) return at;
      way = (x: (at.x - from.x) / d, y: (at.y - from.y) / d);
    }
    final edge = (1 - ink.threshold);
    var t = -ink.width;
    final most = ink.width * 2;
    while (t < most && ink.dark(at.x + way.x * t, at.y + way.y * t) > edge) {
      t += 0.25;
    }
    t -= ink.width / 2;
    at = (x: at.x + way.x * t, y: at.y + way.y * t);
    return p.nearest(at);
  }

  /// The point nearest to all of [pieces], not far from [near].
  Pt _meet(List<StrokePiece> pieces, Pt near) {
    var at = near;
    // Held a little when the pieces run on into each other.
    var hold = 0.0;
    for (var i = 0; i < 20; i++) {
      var xx = hold, xy = 0.0, yy = hold;
      var bx = hold * (near.x - at.x), by = hold * (near.y - at.y);
      for (final p in pieces) {
        final q = p.nearest(at);
        final double nx, ny;
        if (p.line case final l?) {
          (nx, ny) = (-l.dy, l.dx);
        } else {
          final c = p.circle!, d = math.max(distance(at, c.center), 1e-9);
          (nx, ny) = ((at.x - c.center.x) / d, (at.y - c.center.y) / d);
        }
        final off = (q.x - at.x) * nx + (q.y - at.y) * ny;
        xx += nx * nx;
        xy += nx * ny;
        yy += ny * ny;
        bx += nx * off;
        by += ny * off;
      }
      final d = xx * yy - xy * xy;
      if (hold == 0 && d < 0.02) {
        hold = 0.002;
        continue;
      }
      final dx = (bx * yy - by * xy) / d, dy = (by * xx - bx * xy) / d;
      at = (x: at.x + dx, y: at.y + dy);
      if (dx.abs() + dy.abs() < 1e-6) break;
    }
    if (distance(at, near) < ink.width * 4) return at;
    return pieces.first.nearest(near);
  }
}
