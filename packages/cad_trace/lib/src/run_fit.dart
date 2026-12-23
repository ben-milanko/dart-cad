import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'solve.dart';

/// How loose points become lines and arcs. What is 0 is worked out from the
/// points: from how far apart they are, and how thick a line they make.
class RunFitOptions {
  const RunFitOptions({
    this.tolerance = 0,
    this.gap = 0,
    this.shortest = 0,
    this.square = true,
  });

  /// How far a line or arc may be from the points it stands for.
  final double tolerance;

  /// Lines go on over gaps in the points up to this wide.
  final double gap;

  /// Lines and arcs shorter than this are left out.
  final double shortest;

  /// Whether lines that are nearly square to most others become so.
  final bool square;
}

/// Lines and arcs that meet, made by [fitRuns].
class FittedRun {
  const FittedRun(this.vertices, {this.closed = false, this.circle});

  /// Arcs are bulges, as in [CadPolyline].
  final List<CadPolylineVertex> vertices;
  final bool closed;

  /// Its centre and radius, when it is a whole circle.
  final ({Pt center, double radius})? circle;
}

/// Finds the lines, arcs and circles that points lie along, such as a scan
/// of a room cut at some height. They can be in any order and have noise and
/// gaps; those that make no line are left out.
List<FittedRun> fitRuns(
  List<Pt> points, [
  RunFitOptions options = const RunFitOptions(),
]) {
  if (points.length < 12) return const [];
  final fitter = _RunFitter(points, options);
  if (!fitter.measure()) return const [];
  final pieces = fitter.find();
  if (options.square) _square(pieces, fitter.tolerance);
  return _joined(pieces, fitter.join, fitter.tolerance);
}

/// A line or an arc, from [start] to [end].
sealed class _Piece {
  Pt get start;
  Pt get end;
  set start(Pt p);
  set end(Pt p);
  double get length;

  /// Where it meets [other] near [at], or null.
  Pt? meets(_Piece other, Pt at, double slack);

  /// The bulge of a polyline that goes along it.
  double get bulge;

  /// How far off its end can be found where a line touches it, as they are
  /// within [slack] of each other for a while.
  double vague(double slack) => 0;
}

class _Line extends _Piece {
  _Line(this.start, this.end);

  @override
  Pt start, end;

  @override
  double get length => distance(start, end);
  @override
  double get bulge => 0;

  double get angle => math.atan2(end.y - start.y, end.x - start.x);

  @override
  Pt? meets(_Piece other, Pt at, double slack) {
    if (other is! _Line) return other.meets(this, at, slack);
    final ux = end.x - start.x, uy = end.y - start.y;
    final vx = other.end.x - other.start.x, vy = other.end.y - other.start.y;
    final cross = ux * vy - uy * vx;
    // Not of lines nearly in line, which could meet anywhere.
    if (cross.abs() < 0.17 * length * other.length) return null;
    final s =
        ((other.start.x - start.x) * vy - (other.start.y - start.y) * vx) /
        cross;
    return (x: start.x + ux * s, y: start.y + uy * s);
  }
}

class _Arc extends _Piece {
  _Arc(this.center, this.radius, this.from, this.sweep);

  final Pt center;
  final double radius;

  /// Where it starts and how far it goes round, counter-clockwise.
  double from, sweep;

  bool get whole => sweep >= 2 * math.pi - 1e-9;

  Pt _at(double a) =>
      (x: center.x + radius * math.cos(a), y: center.y + radius * math.sin(a));
  double _angleOf(Pt p) => math.atan2(p.y - center.y, p.x - center.x);

  @override
  Pt get start => _at(from);
  @override
  Pt get end => _at(from + sweep);

  /// To the nearest it can be to [p].
  @override
  set start(Pt p) {
    final by = _near(_angleOf(p) - from);
    from += by;
    sweep -= by;
  }

  @override
  set end(Pt p) => sweep += _near(_angleOf(p) - from - sweep);

  static double _near(double a) =>
      a - (a / (2 * math.pi)).roundToDouble() * 2 * math.pi;

  @override
  double get length => radius * sweep;
  @override
  double get bulge => math.tan(sweep / 4);
  @override
  double vague(double slack) => 2 * math.sqrt(2 * radius * slack);

  @override
  Pt? meets(_Piece other, Pt at, double slack) {
    switch (other) {
      case _Line():
        final a = other.angle, c = math.cos(a), s = math.sin(a);
        final dx = center.x - other.start.x, dy = center.y - other.start.y;
        final along = dx * c + dy * s, off = dy * c - dx * s;
        final h2 = radius * radius - off * off;
        // A line that touches it can just miss it.
        if (off.abs() > radius + 3 * slack) return null;
        // Where it touches, two crossings would be either side of it.
        if (off.abs() > radius - 2 * slack) {
          return (x: other.start.x + c * along, y: other.start.y + s * along);
        }
        final h = math.sqrt(math.max(0, h2));
        Pt? best;
        for (final t in [along - h, along + h]) {
          final p = (x: other.start.x + c * t, y: other.start.y + s * t);
          if (best == null || distance(p, at) < distance(best, at)) best = p;
        }
        return best;
      case _Arc():
        final d = distance(center, other.center);
        if (d == 0) return null;
        final a =
            (radius * radius - other.radius * other.radius + d * d) / (2 * d);
        if (a.abs() > radius + slack) return null;
        final h = math.sqrt(math.max(0, radius * radius - a * a));
        final ux = (other.center.x - center.x) / d;
        final uy = (other.center.y - center.y) / d;
        final p = (
          x: center.x + ux * a - uy * h,
          y: center.y + uy * a + ux * h,
        );
        final q = (
          x: center.x + ux * a + uy * h,
          y: center.y + uy * a - ux * h,
        );
        return distance(p, at) < distance(q, at) ? p : q;
    }
  }
}

/// A piece with the points it was found from.
typedef _Found = ({_Piece piece, List<int> points, double score});

class _RunFitter {
  _RunFitter(this.p, this.options);

  final List<Pt> p;
  final RunFitOptions options;

  /// How far apart neighbours are, roughly.
  late double spacing;
  late double tolerance;
  late double gap;
  late double shortest;

  /// How far around a point its direction is looked for.
  late double around;

  /// How far lines go to meet others.
  double get join => math.max(gap, 2 * around);

  late _Buckets _near;

  /// The direction of the points around each; null inside an area and for
  /// strays.
  late final List<({double x, double y})?> _way;

  late final _random = math.Random(1);

  /// Works out the sizes. False when the points make no lines.
  bool measure() {
    var x0 = double.infinity, y0 = double.infinity;
    var x1 = double.negativeInfinity, y1 = double.negativeInfinity;
    for (final q in p) {
      x0 = math.min(x0, q.x);
      y0 = math.min(y0, q.y);
      x1 = math.max(x1, q.x);
      y1 = math.max(y1, q.y);
    }
    final size = math.max(x1 - x0, y1 - y0);
    if (!(size > 0) || !size.isFinite) return false;
    final some = [for (var i = 0; i < 150; i++) _random.nextInt(p.length)];
    const eighth = 8;
    final far = <double>[];
    for (final i in some) {
      final d = Float64List(p.length);
      for (var j = 0; j < p.length; j++) {
        d[j] = _square2(p[i], p[j]);
      }
      d.sort();
      far.add(math.sqrt(d[math.min(eighth, d.length - 1)]));
    }
    far.sort();
    spacing = math.max(far[far.length ~/ 2], size * 1e-5);

    // How thick the lines are: seen from far enough to look like lines.
    _near = _Buckets(p, spacing * 3);
    final thick = <double>[];
    final reach = <double>[];
    for (final i in some) {
      for (var r = spacing * 1.5; r < size * 0.1; r *= 1.5) {
        final s = _spread(_near.within(p[i], r));
        if (s == null || s.thin > s.long * 0.2) continue;
        thick.add(s.thin);
        reach.add(r);
        break;
      }
    }
    if (thick.length < some.length * 0.1) return false;
    thick.sort();
    reach.sort();
    final noise = thick[thick.length ~/ 2];
    tolerance = options.tolerance > 0
        ? options.tolerance
        : math.max(3 * noise, size * 5e-5);
    // With a dozen points or more, as few of them say little about where they
    // are going.
    around = [
      reach[(reach.length * 0.7).floor()],
      3 * tolerance,
      1.5 * spacing,
    ].reduce(math.max);
    gap = options.gap > 0 ? options.gap : math.max(4 * spacing, 6 * tolerance);
    shortest = options.shortest > 0 ? options.shortest : 2 * around;
    _near = _Buckets(p, around);
    _way = [
      for (final q in p)
        switch (_spread(_near.within(q, around))) {
          final s? when s.thin < s.long * 0.35 => (x: s.x, y: s.y),
          _ => null,
        },
    ];
    return true;
  }

  static double _square2(Pt a, Pt b) {
    final x = a.x - b.x, y = a.y - b.y;
    return x * x + y * y;
  }

  /// How [of] spread along the direction [x], [y] and across it.
  ({double x, double y, double long, double thin})? _spread(List<int> of) {
    if (of.length < 5) return null;
    var mx = 0.0, my = 0.0;
    for (final i in of) {
      mx += p[i].x;
      my += p[i].y;
    }
    mx /= of.length;
    my /= of.length;
    var xx = 0.0, xy = 0.0, yy = 0.0;
    for (final i in of) {
      final x = p[i].x - mx, y = p[i].y - my;
      xx += x * x;
      xy += x * y;
      yy += y * y;
    }
    final half = (xx + yy) / 2, d = (xx - yy) / 2;
    final root = math.sqrt(d * d + xy * xy);
    final a = math.atan2(xy, d) / 2;
    return (
      x: math.cos(a),
      y: math.sin(a),
      long: math.sqrt((half + root) / of.length),
      thin: math.sqrt(math.max(0, half - root) / of.length),
    );
  }

  List<_Piece> find() {
    final left = [
      for (var i = 0; i < p.length; i++)
        if (_way[i] != null) i,
    ];
    final used = Uint8List(p.length);
    final out = <_Piece>[];
    var misses = 0;
    while (left.length > 5 && misses < 4) {
      final found = <_Found>[];
      for (var k = 0; k < 24; k++) {
        final seed = left[_random.nextInt(left.length)];
        final line = _line(seed);
        if (line != null) found.add(line);
        final arc = _arc(seed, left);
        if (arc != null) found.add(arc);
      }
      found.sort((a, b) => b.score.compareTo(a.score));
      var any = false;
      for (final f in found) {
        // The small ones wait, as they can be bits of something larger that
        // hasn't been hit on yet, such as a round corner.
        if (f.score < found.first.score / 2) break;
        final own = f.points.where((i) => used[i] == 0).length;
        if (own < f.points.length * 0.9) continue;
        for (final i in f.points) {
          used[i] = 1;
        }
        _use(f.piece, left, used);
        out.add(f.piece);
        any = true;
      }
      misses = any ? 0 : misses + 1;
      left.removeWhere((i) => used[i] == 1);
    }
    return out;
  }

  /// Takes what is near [piece] and not part of it, such as its noise.
  void _use(_Piece piece, List<int> left, Uint8List used) {
    final most = tolerance * 1.6;
    for (final i in left) {
      if (used[i] == 1) continue;
      switch (piece) {
        case _Line():
          final l = piece.length;
          final ux = (piece.end.x - piece.start.x) / l;
          final uy = (piece.end.y - piece.start.y) / l;
          final x = p[i].x - piece.start.x, y = p[i].y - piece.start.y;
          final t = x * ux + y * uy;
          if (t < -most || t > l + most) continue;
          if ((y * ux - x * uy).abs() <= most) used[i] = 1;
        case _Arc():
          if ((distance(p[i], piece.center) - piece.radius).abs() > most) {
            continue;
          }
          final a = (piece._angleOf(p[i]) - piece.from) % (2 * math.pi);
          if (a <= piece.sweep + most / piece.radius) used[i] = 1;
      }
    }
  }

  static final _alike = math.cos(25 * math.pi / 180);

  _Found? _line(int seed) {
    var on = p[seed];
    var ux = _way[seed]!.x, uy = _way[seed]!.y;
    var run = const <(double, int)>[];
    // Further and further along, as it gets surer of the direction.
    for (var reach = around * 2; ; reach *= 2) {
      final along = <(double, int)>[];
      for (var i = 0; i < p.length; i++) {
        final x = p[i].x - on.x, y = p[i].y - on.y;
        if ((y * ux - x * uy).abs() > tolerance) continue;
        final t = x * ux + y * uy;
        if (t.abs() > reach) continue;
        along.add((t, i));
      }
      final s = p[seed];
      // Where points are few, some seem to go another way. They are no part
      // of it, but show that there is no gap.
      final next = _unbroken(along, (s.x - on.x) * ux + (s.y - on.y) * uy, gap)
        ..removeWhere((e) {
          final w = _way[e.$2];
          return w == null || (w.x * ux + w.y * uy).abs() < _alike;
        });
      if (next.length < 5) return null;
      final done = run.isNotEmpty && next.last.$1 - next.first.$1 < reach * 0.9;
      run = next;
      final fit = fitLine([for (final (_, i) in run) p[i]]);
      final turned = fit.dx * ux + fit.dy * uy < 0 ? -1 : 1;
      (on, ux, uy) = (fit.on, fit.dx * turned, fit.dy * turned);
      if (done) break;
    }
    double t(int i) => (p[i].x - on.x) * ux + (p[i].y - on.y) * uy;
    final a = t(run.first.$2), b = t(run.last.$2);
    if (b - a < shortest) return null;
    return (
      piece: _Line(
        (x: on.x + ux * a, y: on.y + uy * a),
        (x: on.x + ux * b, y: on.y + uy * b),
      ),
      points: [for (final (_, i) in run) i],
      score: b - a,
    );
  }

  _Found? _arc(int seed, List<int> left) {
    final s = p[seed], w = _way[seed]!;
    // Near ones say little about how it bends, and far ones may be of
    // something else: some of each.
    final near = [
      for (final reach in const [4, 10, 25])
        _near.within(s, around * reach)
          ..removeWhere((i) => _way[i] == null || distance(p[i], s) < around),
    ];
    _Found? best;
    for (var tries = 0; tries < 9; tries++) {
      final some = near[tries % 3];
      if (some.isEmpty) continue;
      // The centre is where what is square to it in two places crosses.
      final j = some[_random.nextInt(some.length)];
      final q = p[j], v = _way[j]!;
      final cross = w.x * v.y - w.y * v.x;
      if (cross.abs() < 0.05) continue;
      final a = ((q.x - s.x) * v.x + (q.y - s.y) * v.y) / cross;
      Pt center = (x: s.x - w.y * a * -1, y: s.y + w.x * a * -1);
      // Of the two ways round, the one as far from both.
      final other = (x: s.x - w.y * a, y: s.y + w.x * a);
      double uneven(Pt c) => (distance(c, s) - distance(c, q)).abs();
      if (uneven(other) < uneven(center)) center = other;
      var radius = (distance(center, s) + distance(center, q)) / 2;
      if (uneven(center) > 6 * tolerance || radius < 2 * tolerance) continue;
      final found = _grown(seed, left, center, radius, distance(q, s) * 1.5);
      if (found != null && found.score > (best?.score ?? 0)) best = found;
    }
    return best;
  }

  _Found? _grown(
    int seed,
    List<int> left,
    Pt center,
    double radius,
    double reach,
  ) {
    var run = const <(double, int)>[];
    var slack = tolerance * 2;
    var sure = false;
    while (true) {
      final s = math.atan2(p[seed].y - center.y, p[seed].x - center.x);
      final all = <(double, int)>[];
      for (final i in left) {
        final x = p[i].x - center.x, y = p[i].y - center.y;
        final d = math.sqrt(x * x + y * y);
        if ((d - radius).abs() > slack || d == 0) continue;
        final a = _Arc._near(math.atan2(y, x) - s);
        if (a.abs() * radius > reach) continue;
        final w = _way[i]!;
        // On a small one, directions are those of a chord.
        if ((w.y * x - w.x * y).abs() / d < _alike) continue;
        all.add((a, i));
      }
      final whole = reach > radius * 2 * math.pi;
      final next = whole && _goesRound(all, gap / radius)
          ? all
          : _unbroken(all, 0, gap / radius);
      if (next.length < 8) return null;
      final done =
          whole ||
          run.isNotEmpty &&
              (next.last.$1 - next.first.$1) * radius < reach * 0.9;
      run = next;
      final fit = _circle(run);
      if (fit == null) return null;
      (center, radius) = fit;
      slack = tolerance;
      // Once more as far, now that it is known better.
      if (!sure) {
        sure = true;
        continue;
      }
      if (done) break;
      reach *= 2;
    }
    final ends = [
      for (final (_, i) in run)
        math.atan2(p[i].y - center.y, p[i].x - center.x),
    ];
    final round = _goesRound(run, gap / radius);
    var from = 0.0, sweep = 2 * math.pi;
    if (!round) {
      from = ends.first;
      sweep = run.last.$1 - run.first.$1;
      // Too flat to tell from a line, or hardly any of it.
      if (sweep < 0.6 || radius * (1 - math.cos(sweep / 2)) < 3 * tolerance) {
        return null;
      }
    }
    final piece = _Arc(center, radius, from, sweep);
    if (piece.length < shortest) return null;
    return (
      piece: piece,
      points: [for (final (_, i) in run) i],
      // A line has it when it is about as good.
      score: piece.length * 0.8,
    );
  }

  static bool _goesRound(List<(double, int)> of, double gap) {
    if (of.length < 8) return false;
    var last = of.last.$1 - 2 * math.pi;
    for (final (a, _) in of) {
      if (a - last > gap) return false;
      last = a;
    }
    return true;
  }

  (Pt, double)? _circle(List<(double, int)> of) {
    final o = p[of.first.$2];
    final a = [for (var i = 0; i < 3; i++) Float64List(3)];
    final b = Float64List(3);
    for (final (_, i) in of) {
      final x = p[i].x - o.x, y = p[i].y - o.y;
      final row = [x, y, 1.0], z = x * x + y * y;
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          a[r][c] += row[r] * row[c];
        }
        b[r] += row[r] * z;
      }
    }
    final s = solveLinear(a, b);
    if (s == null) return null;
    final x = s[0] / 2, y = s[1] / 2, r2 = s[2] + x * x + y * y;
    if (!(r2 > 0)) return null;
    return ((x: o.x + x, y: o.y + y), math.sqrt(r2));
  }

  /// Sorts [of] and gives those around [at] without a gap wider than [gap].
  static List<(double, int)> _unbroken(
    List<(double, int)> of,
    double at,
    double gap,
  ) {
    if (of.isEmpty) return of;
    of.sort((a, b) => a.$1.compareTo(b.$1));
    var k = 0;
    for (var i = 1; i < of.length; i++) {
      if ((of[i].$1 - at).abs() < (of[k].$1 - at).abs()) k = i;
    }
    var a = k, b = k;
    while (a > 0 && of[a].$1 - of[a - 1].$1 <= gap) {
      a--;
    }
    while (b < of.length - 1 && of[b + 1].$1 - of[b].$1 <= gap) {
      b++;
    }
    return of.sublist(a, b + 1);
  }
}

/// Points by where they are, to find those near others.
class _Buckets {
  _Buckets(this.p, this.size) {
    for (var i = 0; i < p.length; i++) {
      (_of[_key((p[i].x / size).floor(), (p[i].y / size).floor())] ??= []).add(
        i,
      );
    }
  }

  final List<Pt> p;
  final double size;
  final _of = <int, List<int>>{};

  // Far apart may share one, which only takes longer.
  static int _key(int x, int y) =>
      (x & 0x3FFFFFF) * 0x4000000 + (y & 0x3FFFFFF);

  List<int> within(Pt at, double reach) {
    final out = <int>[];
    final n = (reach / size).ceil();
    final cx = (at.x / size).floor(), cy = (at.y / size).floor();
    for (var x = cx - n; x <= cx + n; x++) {
      for (var y = cy - n; y <= cy + n; y++) {
        for (final i in _of[_key(x, y)] ?? const <int>[]) {
          if (distance(p[i], at) <= reach) out.add(i);
        }
      }
    }
    return out;
  }
}

/// Turns lines that are nearly square to most others about their middle, to
/// be exactly so.
void _square(List<_Piece> pieces, double tolerance) {
  final lines = pieces.whereType<_Line>().toList();
  if (lines.isEmpty) return;
  const turn = math.pi / 2;
  double off(double a, double b) {
    final d = (a - b) % turn;
    return d > turn / 2 ? d - turn : d;
  }

  const near = 1.5 * math.pi / 180;
  var main = 0.0, most = 0.0;
  for (final l in lines) {
    var sum = 0.0, turned = 0.0;
    for (final o in lines) {
      final d = off(o.angle, l.angle);
      if (d.abs() > near) continue;
      sum += o.length;
      turned += d * o.length;
    }
    if (sum > most) (most, main) = (sum, l.angle + turned / sum);
  }
  // Along the axes when it is so nearly, as after lining up a scan.
  if (off(main, 0).abs() < 0.004) main = 0;
  for (final l in lines) {
    final d = off(l.angle, main);
    if (d.abs() > near || d.abs() * l.length / 2 > 3 * tolerance) continue;
    final mx = (l.start.x + l.end.x) / 2, my = (l.start.y + l.end.y) / 2;
    final a = l.angle - d, h = l.length / 2;
    l
      ..start = (x: mx - h * math.cos(a), y: my - h * math.sin(a))
      ..end = (x: mx + h * math.cos(a), y: my + h * math.sin(a));
  }
}

/// Takes ends that are near each other to where the pieces meet, and makes
/// one run of pieces that do.
List<FittedRun> _joined(List<_Piece> pieces, double reach, double slack) {
  final out = <FittedRun>[];
  final open = <_Piece>[];
  for (final p in pieces) {
    if (p is _Arc && p.whole) {
      final c = p.center, r = p.radius;
      out.add(
        FittedRun(
          [
            CadPolylineVertex(c.x - r, c.y, bulge: 1),
            CadPolylineVertex(c.x + r, c.y, bulge: 1),
          ],
          closed: true,
          circle: (center: c, radius: r),
        ),
      );
    } else {
      open.add(p);
    }
  }
  Pt end(int e) => e.isEven ? open[e ~/ 2].start : open[e ~/ 2].end;
  final pairs = <(double, int, int, Pt)>[];
  for (var a = 0; a < open.length * 2; a++) {
    for (var b = a + 1; b < open.length * 2; b++) {
      if (a ~/ 2 == b ~/ 2) continue;
      final p = end(a), q = end(b);
      final one = open[a ~/ 2], two = open[b ~/ 2];
      final most = reach + one.vague(slack) + two.vague(slack);
      if (distance(p, q) > 2 * most) continue;
      final at = one.meets(two, (
        x: (p.x + q.x) / 2,
        y: (p.y + q.y) / 2,
      ), slack);
      if (at == null) continue;
      final far = math.max(distance(at, p), distance(at, q));
      if (far > most || far > one.length || far > two.length) continue;
      pairs.add((far, a, b, at));
    }
  }
  pairs.sort((a, b) => a.$1.compareTo(b.$1));
  final to = <int, int>{};
  final at = <int, Pt>{};
  for (final (_, a, b, p) in pairs) {
    if (to.containsKey(a) || to.containsKey(b)) continue;
    to[a] = b;
    to[b] = a;
    at[a] = at[b] = p;
  }
  at.forEach((e, p) {
    if (e.isEven) {
      open[e ~/ 2].start = p;
    } else {
      open[e ~/ 2].end = p;
    }
  });
  final seen = List.filled(open.length, false);
  void follow(int first) {
    final vertices = <CadPolylineVertex>[];
    var e = first;
    var closed = false;
    while (true) {
      final i = e ~/ 2, other = e ^ 1;
      seen[i] = true;
      final p = at[e] ?? end(e);
      final bulge = open[i].bulge * (e.isEven ? 1 : -1);
      vertices.add(CadPolylineVertex(p.x, p.y, bulge: bulge));
      final next = to[other];
      if (next == null) {
        final q = end(other);
        vertices.add(CadPolylineVertex(q.x, q.y));
        break;
      }
      if (seen[next ~/ 2]) {
        closed = next == first;
        break;
      }
      e = next;
    }
    out.add(FittedRun(vertices, closed: closed));
  }

  for (var e = 0; e < open.length * 2; e++) {
    if (!seen[e ~/ 2] && !to.containsKey(e)) follow(e);
  }
  for (var i = 0; i < open.length; i++) {
    if (!seen[i]) follow(i * 2);
  }
  return out;
}
