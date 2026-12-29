import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:cad_trace/cad_trace.dart';

import 'bends.dart';
import 'deviation.dart';
import 'footprint.dart';
import 'plates.dart';
import 'samples.dart';

/// How a scan becomes a part.
class SheetFitOptions {
  const SheetFitOptions({
    this.thickness,
    this.roundTo = 0,
    this.usual = true,
    this.otherSide = false,
    this.perMillimetre = 1,
    this.rule = const KFactorRule(0.4),
  });

  /// Of the sheet, when it is known; otherwise it is measured.
  final double? thickness;

  /// Sizes come out as multiples of this; 0 leaves them as measured.
  final double roundTo;

  /// Whether a measured thickness becomes that of a sheet that is sold, and
  /// bends that are nearly at a usual angle become so.
  final bool usual;

  /// Whether the material is on the other side of the faces that were
  /// scanned than was thought. Makes no difference where both were scanned,
  /// or for a surface of triangles, which has an outside.
  final bool otherSide;

  /// How many of the scan's units a millimetre is.
  final double perMillimetre;
  final BendRule rule;
}

enum SheetFitProblem {
  /// Too few points.
  tooFew,

  /// Nothing large enough is flat.
  noFlat,

  /// Only one side of the sheet was scanned, and none of its edges.
  thicknessUnknown,

  /// What was found doesn't make a part.
  noPart,
}

class SheetFitException implements Exception {
  const SheetFitException(this.problem);
  final SheetFitProblem problem;

  @override
  String toString() => 'SheetFitException: ${problem.name}';
}

/// A bend as it was measured and as it became.
class FittedBend {
  const FittedBend({
    required this.measuredAngle,
    required this.angle,
    required this.measuredRadius,
    required this.radius,
    required this.length,
  });

  /// In radians.
  final double measuredAngle, angle;
  final double measuredRadius, radius, length;
}

/// A sheet metal part that fits a scan.
class SheetFit {
  const SheetFit({
    required this.part,
    required this.frame,
    required this.thickness,
    required this.bends,
    required this.sideKnown,
    required this.leftOut,
    required this.gaps,
    required this.edgesSeen,
    required this.deviation,
  });

  final SheetMetalPart part;

  /// Where the part is in the coordinates of the scan, with its origin.
  final Frame3 frame;

  /// As measured; null when it was given.
  final double? thickness;
  final List<FittedBend> bends;

  /// Whether the scan says on which side of its faces the material is.
  final bool sideKnown;

  /// How many flat pieces no bend was found for, so that they aren't in the
  /// part.
  final int leftOut;

  /// How many places without points were taken for gaps in the scan and not
  /// for holes.
  final int gaps;

  /// The share of the outline that points on the edge of the sheet were
  /// found for. Where there are none, the outline is less certain.
  final double edgesSeen;

  /// Between an even part of the scan and the part.
  final ScanDeviation deviation;
}

/// Finds the sheet metal part that [scan] is of. It should be of one part,
/// with little else. Throws a [SheetFitException] when it can't.
SheetFit fitSheetMetal(
  CadScan scan, [
  SheetFitOptions options = const SheetFitOptions(),
]) => _Fit(Samples.of(scan), options, scan.origin).run();

/// What sheets are sold in, in millimetres.
const _gauges = [
  0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.2, 1.5, 1.6, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, //
  8.0, 10.0, 12.0, 15.0, 16.0, 20.0,
];

/// The outlines of a plate in a frame in the middle of it.
class _Shape {
  _Shape(this.outline, this.holes, this.frame);
  Loop outline;
  List<Loop> holes;
  Frame3 frame;
  final Map<Bend, int> edges = {};
}

class _Fit {
  _Fit(this.s, this.options, this.origin);

  final Samples s;
  final SheetFitOptions options;
  final CadVec3 origin;

  /// How far points may be off what they are on.
  late double off;
  late double t;
  late List<Plate> plates;
  final bends = <Bend>[];
  final angles = <Bend, double>{};
  final radii = <Bend, double>{};
  var sideKnown = true;
  var gaps = 0;
  var edge = 0.0, edgeSeen = 0.0;

  SheetFit run() {
    if (s.length < 500 || s.spacing == 0) {
      throw const SheetFitException(SheetFitProblem.tooFew);
    }
    off = math.max(3.5 * s.noise, 0.05 * s.spacing);
    final regions = findRegions(s, off);
    if (regions.isEmpty) throw const SheetFitException(SheetFitProblem.noFlat);
    final measured = options.thickness == null
        ? findThickness(s, regions, off)
        : null;
    t =
        options.thickness ??
        _usual(
          measured ??
              (throw const SheetFitException(SheetFitProblem.thicknessUnknown)),
        );
    plates = findPlates(s, regions, t, off);
    if (plates.isEmpty) throw const SheetFitException(SheetFitProblem.noFlat);
    _sides();
    _findBends();
    final root = plates.first;
    final joined = _tree(root);
    for (final b in bends) {
      _choose(b);
    }
    _evenRadii();
    final shapes = {for (final p in joined) p: _shape(p)};
    final (part, frame) = _build(root, shapes);
    return _finish(part, frame, measured, plates.length - joined.length);
  }

  double _usual(double t) {
    if (!options.usual) return t;
    final mm = t / options.perMillimetre;
    final near = _gauges.reduce(
      (a, b) => (a - mm).abs() <= (b - mm).abs() ? a : b,
    );
    return (near - mm).abs() < math.max(0.08, mm * 0.05)
        ? near * options.perMillimetre
        : t;
  }

  /// Says where the material is for plates of which one side was seen, from
  /// points on their edges.
  void _sides() {
    final pts = s.p, nrm = s.n;
    final minH = math.max(off, t * 0.25), maxH = t * 0.9;
    final slack = s.spacing;
    for (final p in plates) {
      if (p.side == 0) {
        final r = p.regions.first;
        final px = p.point.x, py = p.point.y, pz = p.point.z;
        final pnx = p.normal.x, pny = p.normal.y, pnz = p.normal.z;
        final rf = r.frame;
        final rox = rf.origin.x, roy = rf.origin.y, roz = rf.origin.z;
        final rxx = rf.x.x, rxy = rf.x.y, rxz = rf.x.z;
        final ryx = rf.y.x, ryy = rf.y.y, ryz = rf.y.z;
        final fp = r.footprint;
        var above = 0, below = 0;
        for (var o = 0; o < pts.length; o += 3) {
          final x = pts[o], y = pts[o + 1], z = pts[o + 2];
          final h = (x - px) * pnx + (y - py) * pny + (z - pz) * pnz;
          final ah = h < 0 ? -h : h;
          if (ah < minH || ah > maxH) continue;
          final dot = nrm[o] * pnx + nrm[o + 1] * pny + nrm[o + 2] * pnz;
          if (dot.abs() > 0.5) continue;
          final dx = x - rox, dy = y - roy, dz = z - roz;
          if (!fp.covers(
            dx * rxx + dy * rxy + dz * rxz,
            dx * ryx + dy * ryy + dz * ryz,
            slack,
          )) {
            continue;
          }
          h > 0 ? above++ : below++;
        }
        if (math.max(above, below) > 25) {
          if (above > below * 4) p.side = 1;
          if (below > above * 4) p.side = -1;
        }
      }
      if (p.side != 0) p.settle(p.side, t);
    }
  }

  void _findBends() {
    final known = <(Plate, Plate), Bend?>{};
    while (true) {
      final all = <Bend>[];
      for (final (i, a) in plates.indexed) {
        for (final b in plates.skip(i + 1)) {
          final open = !a.settled || !b.settled;
          if (open) known.remove((a, b));
          final bend = known.putIfAbsent((
            a,
            b,
          ), () => findBend(s, a, b, t, off));
          if (bend != null) all.add(bend);
        }
      }
      bends
        ..clear()
        ..addAll(all);
      if (plates.every((p) => p.settled)) return;
      // The surest of those that say something new.
      final loose = all.where((b) => !b.a.settled || !b.b.settled).toList()
        ..sort((a, b) => a.error.compareTo(b.error));
      if (loose.isEmpty) {
        for (final p in plates) {
          if (p.settled) continue;
          if (p == plates.first) sideKnown = false;
          p.settle(options.otherSide ? 1 : -1, t);
        }
        known.clear();
        continue;
      }
      final b = loose.first;
      final guess = !b.a.settled && !b.b.settled;
      var sideA = b.sideA, sideB = b.sideB;
      if (guess && options.otherSide) (sideA, sideB) = (-sideA, -sideB);
      if (guess) sideKnown = false;
      b.a.settle(sideA, t);
      b.b.settle(sideB, t);
      known.removeWhere((k, _) => k.$1 == b.a || k.$2 == b.a);
      known.removeWhere((k, _) => k.$1 == b.b || k.$2 == b.b);
    }
  }

  /// Keeps the bends that join all that can be reached from [root], and
  /// turns the plates so that their normals are all on the same side of the
  /// sheet: the one that most of its bends are towards.
  List<Plate> _tree(Plate root) {
    final reached = [root];
    final kept = <Bend>[];
    while (true) {
      Bend? next;
      for (final b in bends) {
        if (reached.contains(b.a) == reached.contains(b.b)) continue;
        if (next == null || b.to - b.from > next.to - next.from) next = b;
      }
      if (next == null) break;
      kept.add(next);
      reached.add(reached.contains(next.a) ? next.b : next.a);
    }
    bends
      ..clear()
      ..addAll(kept);
    bool up(Bend b, Plate p) => b.inward(p).dot(p.normal) > 0;
    var most = 0.0;
    for (final b in kept) {
      if (b.a == root || b.b == root) {
        most += (b.to - b.from) * (up(b, root) ? 1 : -1);
      }
    }
    if (most < 0) root.turn();
    final done = {root};
    for (final b in kept) {
      final from = done.contains(b.a) ? b.a : b.b, to = b.other(from);
      if (up(b, from) != up(b, to)) to.turn();
      done.add(to);
    }
    return reached;
  }

  void _choose(Bend b) {
    final degrees = b.angle * 180 / math.pi;
    var a = degrees;
    if (options.usual) {
      a = (degrees / 15).round() * 15;
      if ((a - degrees).abs() > 1.2) a = (degrees * 2).round() / 2;
    }
    angles[b] = a * math.pi / 180;
    radii[b] = b.radius;
  }

  /// Bends made with the same tool have the same radius.
  void _evenRadii() {
    final left = [...bends]..sort((a, b) => a.radius.compareTo(b.radius));
    while (left.isNotEmpty) {
      final first = left.first.radius;
      final same = left
          .where((b) => b.radius <= first + math.max(t * 0.4, first * 0.3))
          .toList();
      left.removeWhere(same.contains);
      var sum = 0.0, length = 0.0;
      for (final b in same) {
        sum += b.radius * (b.to - b.from);
        length += b.to - b.from;
      }
      var r = sum / length;
      final step = options.roundTo > 0
          ? math.min(options.roundTo, 0.5 * options.perMillimetre)
          : 0.01 * options.perMillimetre;
      r = (r / step).round() * step;
      for (final b in same) {
        radii[b] = r;
      }
    }
  }

  /// How far the flat part of a plate ends before the outside of the bend.
  double _setback(double angle, double radius) =>
      (radius + t) * (angle < math.pi / 2 ? math.tan(angle / 2) : 1);

  _Shape _shape(Plate p) {
    final own = [
      for (final b in bends)
        if (b.a == p || b.b == p) b,
    ]..sort((a, b) => (b.to - b.from).compareTo(a.to - a.from));
    final f = frameAt(
      p.point,
      p.normal,
      own.isEmpty ? p.regions.first.frame.x : own.first.axis,
    );
    // Where its faces and edges were seen, seen from above. Not past the
    // lines where it starts to bend.
    final ends = [
      for (final b in own)
        (
          bend: b,
          at: f.local(b.origin),
          x: f.inverse.moveVector(b.axis),
          into: f.inverse.moveVector(b.into(p)),
          cut: (b.radius + t / 2) * math.tan(b.angle / 2),
        ),
    ];
    final flat = <double>[], rim = <double>[];
    final slack = math.max(off, s.spacing * 0.2);
    final band = t / 2 - math.min(t * 0.35, math.max(off * 1.1, t * 0.2));
    var x0 = double.infinity, y0 = x0, x1 = -x0, y1 = -x0;
    for (final r in p.regions) {
      for (final i in r.samples) {
        final q = f.local(s.at(i));
        x0 = math.min(x0, q.x);
        x1 = math.max(x1, q.x);
        y0 = math.min(y0, q.y);
        y1 = math.max(y1, q.y);
      }
    }
    final wide = s.spacing * 3;
    bool bent(double x, double y) => ends.any((e) {
      final dx = x - e.at.x, dy = y - e.at.y;
      final z = dx * e.x.x + dy * e.x.y;
      return z > e.bend.from - wide &&
          z < e.bend.to + wide &&
          dx * e.into.x + dy * e.into.y < e.cut + slack * 0.2;
    });
    final faces = <int>{for (final r in p.regions) ...r.samples};
    for (var i = 0; i < s.length; i++) {
      final q = f.local(s.at(i));
      if (q.x < x0 - wide || q.x > x1 + wide) continue;
      if (q.y < y0 - wide || q.y > y1 + wide) continue;
      if (faces.contains(i)) {
        if (!bent(q.x, q.y)) flat.addAll([q.x, q.y]);
      } else if (q.z.abs() < band &&
          s.way(i).dot(p.normal).abs() < 0.75 &&
          !bent(q.x, q.y)) {
        rim.addAll([q.x, q.y]);
      }
    }
    if (flat.length < 40) throw const SheetFitException(SheetFitProblem.noPart);
    // How far apart its points are if both of its sides are taken together.
    final rough = Footprint(Float64List.fromList(flat), s.spacing * 2.1);
    final apart = math.sqrt(rough.area / (flat.length / 2));
    final reach = math.max(apart, s.spacing * 0.5) * 2.1;
    final edges = _Rim(
      rim,
      reach,
      // At least a third of those there should be.
      band * 2 / (s.spacing * s.spacing) / 3,
    );
    // With those on the edges, which make its outline smooth.
    final all = Float64List.fromList([...flat, ...edges.together()]);
    final cover = Footprint(all, reach);
    final loops = cover.loops();
    if (loops.isEmpty) throw const SheetFitException(SheetFitProblem.noPart);
    final outer = loops.reduce((a, b) => areaOf(a) >= areaOf(b) ? a : b);

    final fixed = <List<Pt>>[];
    bool atBend(Pt q) {
      for (final e in ends) {
        final dx = q.x - e.at.x, dy = q.y - e.at.y;
        final z = dx * e.x.x + dy * e.x.y;
        if (z < e.bend.from - wide || z > e.bend.to + wide) continue;
        if (dx * e.into.x + dy * e.into.y < e.cut + reach) return true;
      }
      return false;
    }

    var (out, marks, seen, length) = _corrected(outer, edges, apart, atBend);
    edge += length;
    edgeSeen += seen;
    // Whether edges were scanned at all, so that a hole has some too.
    final edged = seen > length * 0.6;
    // Drawn out to where the outside of the bend is, as that is where sizes
    // are measured from.
    final moved = <Bend, bool>{};
    var rimmed = out;
    for (final e in ends) {
      double along(Pt q) => (q.x - e.at.x) * e.x.x + (q.y - e.at.y) * e.x.y;
      double into(Pt q) =>
          (q.x - e.at.x) * e.into.x + (q.y - e.at.y) * e.into.y;
      var past = 0.0;
      for (var i = 0; i < rimmed.length; i++) {
        final a = rimmed[i], b = rimmed[(i + 1) % rimmed.length];
        final z = along(a);
        if (z > e.bend.from - wide && z < e.bend.to + wide) continue;
        if ((into(a) - e.cut).abs() > reach) continue;
        past += (along(b) - z).abs();
      }
      final whole = past < reach * 1.5;
      moved[e.bend] = whole;
      final to = whole ? e.cut - _setback(e.bend.angle, e.bend.radius) : e.cut;
      final more = whole ? wide + reach * 2 : wide;
      final onto = [
        for (final q in rimmed)
          along(q) > e.bend.from - more &&
              along(q) < e.bend.to + more &&
              into(q) < e.cut + reach * 1.2,
      ];
      // Where the outline leaves the bend and comes back without an edge,
      // that is a gap.
      final gone = List.filled(rimmed.length, false);
      final n = rimmed.length, runs = <(int, int)>[];
      for (var i = 0; i < n; i++) {
        if (!onto[i] || onto[(i + 1) % n]) continue;
        var j = i + 1;
        while (!onto[j % n]) {
          j++;
        }
        runs.add((i + 1, j));
      }
      runs.sort((a, b) => (b.$2 - b.$1).compareTo(a.$2 - a.$1));
      for (final (i, j) in runs.skip(1)) {
        final kept = [
          for (var k = i; k < j; k++)
            if (marks[k % n]) k,
        ];
        if (!edged || kept.length > (j - i) * 0.6) continue;
        for (var k = i; k < j; k++) {
          gone[k % n] = true;
        }
      }
      final next = <Pt>[], seen = <bool>[];
      for (final (i, q) in rimmed.indexed) {
        if (gone[i]) continue;
        final by = onto[i] ? to - into(q) : 0.0;
        next.add((x: q.x + e.into.x * by, y: q.y + e.into.y * by));
        seen.add(marks[i] || onto[i]);
      }
      rimmed = next;
      marks = seen;
    }
    if (edged) rimmed = _bridged(rimmed, marks, reach);
    fixed.add(_filled(rimmed, cover.cell * 1.5));
    // How far the outline is off typically.
    final spread = math.max(
      apart * (seen > length * 0.8 ? 0.25 : 0.4),
      s.noise,
    );
    for (final loop in loops) {
      if (loop == outer || areaOf(loop) > 0) continue;
      final area = -areaOf(loop);
      if (area < reach * reach * 4) continue;
      var (hole, marks, seen, length) = _corrected(
        loop,
        edges,
        apart,
        (_) => false,
      );
      if (seen < length * 0.4 && (edged || !_clean(hole, apart))) {
        gaps++;
        continue;
      }
      if (edged && seen < length * 0.85) {
        // A round hole that a gap runs into.
        final on = [
          for (final (i, q) in hole.indexed)
            if (marks[i]) q,
        ];
        if (_roundOf(on, math.max(spread, s.noise)) case final c?) {
          hole = [
            for (var i = 60; i > 0; i--)
              (
                x: c.center.x + c.radius * math.cos(i * math.pi / 30),
                y: c.center.y + c.radius * math.sin(i * math.pi / 30),
              ),
          ];
        }
      }
      fixed.add(hole);
    }
    final fitted = fitOutlines(
      fixed,
      OutlineFitOptions(
        tolerance: spread * 3,
        blur: cover.reach * 0.8,
        noise: spread,
        roundTo: options.roundTo,
      ),
    );
    if (fitted.outlines.isEmpty) {
      throw const SheetFitException(SheetFitProblem.noPart);
    }
    final o = fitted.back(0, 0), x = fitted.back(1, 0);
    final frame = frameAt(
      f.at(o.x, o.y),
      f.z,
      f.x * (x.x - o.x) + f.y * (x.y - o.y),
    );
    final near = spread * 3, short = cover.reach * 2;
    final shape = _Shape(
      _uncrossed(
        _plainer(
          _plainer(fitted.outlines.first.vertices, near, short),
          near,
          short,
        ),
      ),
      [
        for (final h in fitted.outlines.skip(1))
          if (h.circle case final c?)
            circleLoop(c.center.x, c.center.y, c.radius)
          else
            _plainer(
              loopArea(h.vertices) < 0 ? reverseLoop(h.vertices) : h.vertices,
              near,
              short,
            ),
      ],
      frame,
    );
    _nearlyEven(shape);
    // The sides at bends go to where the flat part ends.
    for (final e in ends) {
      final whole = moved[e.bend]!;
      _slide(shape, p, e.bend, reach, whole: whole);
    }
    if (ends.isNotEmpty) {
      shape.outline = _uncrossed(_plainer(shape.outline, near, short));
    }
    for (final e in ends) {
      final to = moved[e.bend]!
          ? e.cut - _setback(e.bend.angle, e.bend.radius) + _back(e.bend)
          : e.cut;
      final (best, most, _) = _along(shape, p, e.bend, to, reach);
      if (best != null && most > (e.bend.to - e.bend.from) * 0.25) {
        shape.edges[e.bend] = best;
      }
    }
    return shape;
  }

  /// Corners that are nearly at a multiple of what sizes are rounded to go
  /// there.
  void _nearlyEven(_Shape shape) {
    if (options.roundTo <= 0) return;
    Loop all(Loop l) => [
      for (final v in l)
        CadPolylineVertex(_even(v.x), _even(v.y), bulge: v.bulge),
    ];
    shape.outline = all(shape.outline);
    shape.holes = [for (final h in shape.holes) h.length == 2 ? h : all(h)];
  }

  double _even(double v) {
    final step = options.roundTo;
    if (step <= 0) return v;
    final to = (v / step).round() * step;
    return (v - to).abs() < step * 0.15 ? to : v;
  }

  /// What the bend as chosen takes of the flat part.
  double _back(Bend b) => _setback(angles[b]!, radii[b]!);

  /// The sides of [shape] beside [b] that are [to] from where the middles of
  /// both plates would meet: the longest, how long it is, and all.
  (int?, double, List<int>) _along(
    _Shape shape,
    Plate p,
    Bend b,
    double to,
    double reach,
  ) {
    final f = shape.frame;
    final at = f.local(b.origin);
    final axis = f.inverse.moveVector(b.axis);
    final into = f.inverse.moveVector(b.into(p));
    final loop = shape.outline, n = loop.length;
    int? best;
    var most = 0.0;
    final all = <int>[];
    for (var i = 0; i < n; i++) {
      final v = loop[i], w = loop[(i + 1) % n];
      if (v.bulge != 0) continue;
      double off(CadPolylineVertex v) =>
          ((v.x - at.x) * into.x + (v.y - at.y) * into.y - to).abs();
      if (math.max(off(v), off(w)) > reach + options.roundTo) continue;
      final a = (v.x - at.x) * axis.x + (v.y - at.y) * axis.y;
      final c = (w.x - at.x) * axis.x + (w.y - at.y) * axis.y;
      final shared =
          math.min(math.max(a, c), b.to) - math.max(math.min(a, c), b.from);
      if (shared > 0) all.add(i);
      if (shared > most) (best, most) = (i, shared);
    }
    return (best, most, all);
  }

  /// Moves the sides of [shape] that are on the outside of [b] back by what
  /// the bend takes, along the sides next to them. Where they aren't
  /// [whole], they already are where it starts.
  void _slide(
    _Shape shape,
    Plate p,
    Bend b,
    double reach, {
    required bool whole,
  }) {
    final to =
        (b.radius + t / 2) * math.tan(b.angle / 2) -
        (whole ? _setback(b.angle, b.radius) : 0);
    final (_, _, sides) = _along(shape, p, b, to, reach);
    final into = shape.frame.inverse.moveVector(b.into(p));
    final back = whole ? _back(b) : 0.0;
    final ix = into.x, iy = into.y;
    final at = shape.frame.local(b.origin);
    // First exactly onto the line, which is known better than any side.
    var onto = to + at.x * ix + at.y * iy;
    final step = options.roundTo;
    if (step > 0 && math.max(ix.abs(), iy.abs()) > 1 - 1e-4) {
      onto = (onto / step).round() * step;
    }
    final loop = [...shape.outline], n = loop.length;
    for (final i in sides) {
      for (final j in [i, (i + 1) % n]) {
        final v = loop[j];
        final by = onto - v.x * ix - v.y * iy;
        loop[j] = CadPolylineVertex(
          v.x + ix * by,
          v.y + iy * by,
          bulge: v.bulge,
        );
      }
    }
    CadPolylineVertex slid(
      CadPolylineVertex v,
      CadPolylineVertex to,
      bool arc,
    ) {
      final dx = to.x - v.x, dy = to.y - v.y;
      final up = dx * ix + dy * iy;
      if (arc || up < 0.3 * math.sqrt(dx * dx + dy * dy)) {
        return CadPolylineVertex(
          v.x + ix * back,
          v.y + iy * back,
          bulge: v.bulge,
        );
      }
      return CadPolylineVertex(
        v.x + dx * back / up,
        v.y + dy * back / up,
        bulge: v.bulge,
      );
    }

    final moved = [...loop];
    for (final i in sides) {
      final j = (i + 1) % n;
      final before = loop[(i + n - 1) % n], after = loop[(i + 2) % n];
      moved[i] = slid(loop[i], before, before.bulge.abs() > 1e-3);
      moved[j] = slid(loop[j], after, loop[j].bulge.abs() > 1e-3);
    }
    shape.outline = moved;
  }

  /// [loop] moved out to where the edge of the sheet is: where points on it
  /// are, or by how far the outermost points usually are from it. Also how
  /// much of its length there were such points for, leaving out what [skip]
  /// says.
  (List<Pt>, List<bool>, double, double) _corrected(
    List<Pt> loop,
    _Rim rim,
    double apart,
    bool Function(Pt) skip,
  ) {
    final n = loop.length;
    final ways = <(Pt, double, double)>[];
    final marks = <bool>[], bent = <bool>[], steps = <double>[];
    final k = math.min(6, n ~/ 6);
    for (var i = 0; i < n; i++) {
      final q = loop[i];
      final a = loop[(i + n - k) % n], b = loop[(i + k) % n];
      final l = _apart(a, b);
      if (l == 0) continue;
      // The covered side is on the left.
      final nx = (b.y - a.y) / l, ny = -(b.x - a.x) / l;
      ways.add((q, nx, ny));
      steps.add(_apart(q, loop[(i + 1) % n]));
      bent.add(skip(q));
      marks.add(rim.seen(q, nx, ny));
    }
    final m = marks.length;
    // Between places where the edge was seen it isn't far either.
    final first = marks.indexOf(true);
    if (first >= 0) {
      for (var i = first; i < first + m; i++) {
        if (marks[i % m]) continue;
        var j = i, long = 0.0;
        while (!marks[j % m]) {
          long += steps[j % m];
          j++;
        }
        if (long < rim.reach * 2.5) {
          for (var k = i; k < j; k++) {
            marks[k % m] = true;
          }
        }
        i = j;
      }
    }
    final out = <Pt>[];
    var seen = 0.0, length = 0.0;
    for (final (i, (q, nx, ny)) in ways.indexed) {
      if (!bent[i]) {
        length += steps[i];
        if (marks[i]) seen += steps[i];
      }
      // Noise carries the outermost ones past it a little.
      final by = marks[i] ? -s.noise * 0.5 : apart * 0.62;
      out.add((x: q.x + nx * by, y: q.y + ny * by));
    }
    return (out, marks, seen, length);
  }

  /// [loop] with more points where they are further apart than [step].
  static List<Pt> _filled(List<Pt> loop, double step) {
    final out = <Pt>[];
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      final dx = b.x - a.x, dy = b.y - a.y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < 1e-9) continue;
      final n = (d / step).ceil();
      for (var k = 0; k < n; k++) {
        out.add((x: a.x + dx * k / n, y: a.y + dy * k / n));
      }
    }
    return out;
  }

  /// [loop] without what is too small to be told from noise: corners less
  /// than [near] off a straight line, sides that hardly slant, and corners
  /// cut by less than [short].
  static Loop _plainer(Loop loop, double near, double short) {
    var out = [
      for (final (i, v) in loop.indexed)
        // An arc that is hardly one, or nearly a circle.
        if (v.bulge.abs() > 1.35 ||
            v.bulge.abs() * _far(v, loop[(i + 1) % loop.length]) / 2 < near)
          CadPolylineVertex(v.x, v.y)
        else
          v,
    ];
    CadPolylineVertex at(int i) => out[i % out.length];
    for (var i = 0; i < out.length && out.length > 4; i++) {
      final n = out.length;
      final a = at(i + n - 1), v = at(i), w = at(i + 1), b = at(i + 2);
      if (a.bulge != 0 || v.bulge != 0 || w.bulge != 0) continue;
      if (_far(v, w) > short) continue;
      final cross = (v.x - a.x) * (b.y - w.y) - (v.y - a.y) * (b.x - w.x);
      final size = _far(a, v) * _far(w, b);
      // Not between sides that go the same way: that is a step.
      if (_far(a, v) < short || _far(w, b) < short) continue;
      if (cross.abs() < size * 0.3) continue;
      final t = ((w.x - a.x) * (b.y - w.y) - (w.y - a.y) * (b.x - w.x)) / cross;
      final p = CadPolylineVertex(a.x + (v.x - a.x) * t, a.y + (v.y - a.y) * t);
      if (_far(p, v) > short || _far(p, w) > short) continue;
      out[i] = p;
      out.removeAt((i + 1) % n);
    }
    while (out.length > 3) {
      final n = out.length;
      int? least;
      var best = near;
      for (var i = 0; i < n; i++) {
        final a = out[(i + n - 1) % n], v = out[i], b = out[(i + 1) % n];
        if (a.bulge != 0 || v.bulge != 0) continue;
        final l = _far(a, b);
        if (l == 0) {
          (least, best) = (i, -1);
          continue;
        }
        final dx = (b.x - a.x) / l, dy = (b.y - a.y) / l;
        final along = (v.x - a.x) * dx + (v.y - a.y) * dy;
        final off = ((v.x - a.x) * dy - (v.y - a.y) * dx).abs();
        // One that sticks out along the line is a spike.
        if (along < -short || along > l + short || off >= best) continue;
        (least, best) = (i, off);
      }
      if (least == null) break;
      out.removeAt(least);
    }
    // Dents in a side that otherwise goes straight on.
    for (var many = 3; many > 0; many--) {
      for (var i = 0; i < out.length && out.length > many + 3; i++) {
        final n = out.length;
        final a = at(i), v = at(i + 1), w = at(i + many), b = at(i + many + 1);
        final l = _far(a, b);
        if (l == 0 || a.bulge != 0 || w.bulge != 0) continue;
        final wide = _far(v, w);
        if (wide > short * 2.2 || _far(a, v) + _far(w, b) < short) {
          continue;
        }
        final dx = (b.x - a.x) / l, dy = (b.y - a.y) / l;
        double off(CadPolylineVertex p) =>
            ((p.x - a.x) * dy - (p.y - a.y) * dx).abs();
        double along(CadPolylineVertex p) =>
            (p.x - a.x) * dx + (p.y - a.y) * dy;
        final all = [for (var k = 1; k <= many; k++) at(i + k)];
        if (off(v) > near || off(w) > near) continue;
        final deep = wide < short ? short * 3 : short;
        if (all.any((p) => off(p) > deep || along(p) < 0 || along(p) > l)) {
          continue;
        }
        final gone = {for (var k = 1; k <= many; k++) (i + k) % n};
        out = [
          for (var k = 0; k < n; k++)
            if (!gone.contains(k)) out[k],
        ];
        i = -1;
      }
    }
    // The longest sides say where the others go.
    final n = out.length;
    final x = <int, double>{}, y = <int, double>{};
    final sides = [
      for (var i = 0; i < n; i++) i,
    ]..sort((i, j) => _far(at(j), at(j + 1)).compareTo(_far(at(i), at(i + 1))));
    for (final i in sides) {
      final v = at(i), w = at(i + 1), j = (i + 1) % n;
      if (v.bulge != 0) continue;
      final dx = (w.x - v.x).abs(), dy = (w.y - v.y).abs();
      final (least, most, set) = dx < dy ? (dx, dy, x) : (dy, dx, y);
      if (least > near * 1.5 || least > most * 0.3) continue;
      final to =
          set[i] ?? set[j] ?? (dx < dy ? (v.x + w.x) / 2 : (v.y + w.y) / 2);
      set.putIfAbsent(i, () => to);
      set.putIfAbsent(j, () => to);
    }
    return [
      for (final (i, v) in out.indexed)
        CadPolylineVertex(x[i] ?? v.x, y[i] ?? v.y, bulge: v.bulge),
    ];
  }

  /// [loop] without the corners that make it cross itself.
  static Loop _uncrossed(Loop loop) {
    var out = loop;
    for (var tries = 0; tries < 8; tries++) {
      if (!loopsCross(flattenLoop(out))) return out;
      final n = out.length, area = loopArea(out);
      Loop? best;
      var least = double.infinity;
      for (var many = 1; many <= math.min(5, n - 3); many++) {
        for (var i = 0; i < n; i++) {
          final gone = {for (var k = 0; k < many; k++) (i + k) % n};
          final before = (i + n - 1) % n;
          final next = [
            for (var k = 0; k < n; k++)
              if (!gone.contains(k))
                k == before ? CadPolylineVertex(out[k].x, out[k].y) : out[k],
          ];
          final change = (loopArea(next) - area).abs() + many * 1e-3;
          if (change >= least || loopsCross(flattenLoop(next))) continue;
          (best, least) = (next, change);
        }
      }
      // More than one place: the shortest side goes.
      if (best == null) {
        if (n < 5) break;
        final i = Iterable<int>.generate(n).reduce(
          (i, j) =>
              _far(out[i], out[(i + 1) % n]) <= _far(out[j], out[(j + 1) % n])
              ? i
              : j,
        );
        best = [...out]..removeAt(i);
      }
      out = best;
    }
    return out;
  }

  static double _apart(Pt a, Pt b) =>
      math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

  static double _far(CadPolylineVertex a, CadPolylineVertex b) =>
      math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

  /// [loop] straight on over the parts where no edge was found and it bends
  /// in, but goes on in line after them: bites that are missing in the scan.
  static List<Pt> _bridged(List<Pt> loop, List<bool> seen, double reach) {
    final n = loop.length;
    final first = seen.indexOf(true);
    if (first < 0 || n < 60) return loop;
    Pt at(int i) => loop[i % n];
    final out = <Pt>[];
    for (var i = first; i < first + n; i++) {
      if (seen[i % n]) {
        out.add(at(i));
        continue;
      }
      var j = i;
      while (!seen[j % n]) {
        j++;
      }
      // The directions before and after it, from a little further off, as
      // the outline starts to turn before the edge is lost.
      const back = 12;
      final off = math.min(8, out.length - 1);
      final a = at(i + n - 1 - off), b = at(j + off);
      final a0 = at(i + n - 1 - off - back), b1 = at(j + off + back);
      final l = _apart(a, b), la = _apart(a0, a), lb = _apart(b, b1);
      final straight =
          l > reach &&
          la > 0 &&
          lb > 0 &&
          ((a.x - a0.x) * (b.x - a.x) + (a.y - a0.y) * (b.y - a.y)) >
              0.99 * la * l &&
          ((b1.x - b.x) * (b.x - a.x) + (b1.y - b.y) * (b.y - a.y)) >
              0.99 * lb * l;
      if (!straight && l > reach && la > 0 && lb > 0) {
        // A corner that is missing.
        final ux = (a.x - a0.x) / la, uy = (a.y - a0.y) / la;
        final vx = (b1.x - b.x) / lb, vy = (b1.y - b.y) / lb;
        final cross = ux * vy - uy * vx;
        if (cross > 0.9) {
          final far = ((b.x - a.x) * vy - (b.y - a.y) * vx) / cross;
          final p = (x: a.x + ux * far, y: a.y + uy * far);
          if (far > 0 &&
              far < reach * 9 &&
              _apart(p, b) < reach * 9 &&
              (b.x - p.x) * vx + (b.y - p.y) * vy > 0) {
            out
              ..length -= off
              ..add(p);
            i = j + off - 1;
            continue;
          }
        }
      }
      if (straight) {
        // Only over what was missing: what sticks out is there.
        final into = [
          for (var k = i; k < j; k++)
            ((at(k).x - a.x) * (b.y - a.y) - (at(k).y - a.y) * (b.x - a.x)) / l,
        ];
        if (into.every((d) => d < reach * 0.5)) {
          out.length -= off;
          i = j + off - 1;
          continue;
        }
      }
      for (var k = i; k < j; k++) {
        out.add(at(k));
      }
      i = j - 1;
    }
    return out;
  }

  /// The circle that [on] are part of, if they are.
  static ({Pt center, double radius})? _roundOf(List<Pt> on, double noise) {
    final c = on.length < 12 ? null : fitCircle(on);
    if (c == null) return null;
    var sum = 0.0, x = 0.0, y = 0.0;
    for (final p in on) {
      final d = _apart(p, c.center);
      sum += (d - c.radius) * (d - c.radius);
      x += (p.x - c.center.x) / d;
      y += (p.y - c.center.y) / d;
    }
    // At least a third of the way round.
    final lean = math.sqrt(x * x + y * y) / on.length;
    return math.sqrt(sum / on.length) < noise * 1.5 && lean < 0.8 ? c : null;
  }

  /// Whether [hole] is of a shape that is made on purpose.
  static bool _clean(List<Pt> hole, double apart) {
    final one = fitOutlines([
      hole.reversed.toList(),
    ], OutlineFitOptions(tolerance: apart * 0.6, blur: apart * 2));
    final o = one.outlines.firstOrNull;
    if (o == null) return false;
    return o.circle != null || o.vertices.length <= 4 && o.error < apart * 0.4;
  }

  (SheetMetalPart, Frame3) _build(Plate root, Map<Plate, _Shape> shapes) {
    final shape = shapes[root]!;
    final low = shape.outline.fold((
      x: double.infinity,
      y: double.infinity,
    ), (m, v) => (x: math.min(m.x, v.x), y: math.min(m.y, v.y)));
    CadVec3 shift(CadVec3 p) => CadVec3(p.x - low.x, p.y - low.y);
    final f = shape.frame;
    final common = <double, double>{};
    for (final b in bends) {
      common[radii[b]!] = (common[radii[b]!] ?? 0) + b.to - b.from;
    }
    final radius = common.isEmpty
        ? t
        : common.keys.reduce((a, b) => common[a]! >= common[b]! ? a : b);
    try {
      return (
        SheetMetalPart(
          outline: mapLoop(shape.outline, shift),
          thickness: t,
          radius: radius,
          rule: options.rule,
          holes: [for (final h in shape.holes) mapLoop(h, shift)],
          flanges: _flanges(root, null, shapes, shape.outline, (e) => e),
        ),
        Frame3(f.at(low.x, low.y, -t / 2), f.x, f.y, f.z),
      );
    } on SheetMetalException {
      throw const SheetFitException(SheetFitProblem.noPart);
    }
  }

  var unmade = 0;

  /// The flanges on [p], whose edges have the numbers that [edgeOf] gives.
  List<SheetFlange> _flanges(
    Plate p,
    Bend? from,
    Map<Plate, _Shape> shapes,
    Loop outline,
    int Function(int) edgeOf,
  ) {
    final own = shapes[p]!;
    final out = <SheetFlange>[];
    for (final b in bends) {
      if (b == from || b.a != p && b.b != p) continue;
      final q = b.other(p), far = shapes[q]!;
      final e = own.edges[b], g = far.edges[b];
      if (e == null || g == null) {
        unmade += _count(q, b);
        continue;
      }
      final n = own.outline.length, m = far.outline.length;
      CadVec3 world(_Shape s, int i) {
        final v = s.outline[i % s.outline.length];
        return s.frame.at(v.x, v.y);
      }

      // From the end of the edge to its start, as flanges have it.
      final end = world(own, (e + 1) % n), start = world(own, e);
      final way = (start - end).normalized(), wide = (start - end).length;
      final a = far.outline[g], c = far.outline[(g + 1) % m];
      final snap = math.max(options.roundTo * 0.6, s.spacing * 1.2);
      double tidy(double v) => options.roundTo > 0
          ? (v / options.roundTo).round() * options.roundTo
          : v;
      final width = math.sqrt(
        (c.x - a.x) * (c.x - a.x) + (c.y - a.y) * (c.y - a.y),
      );
      // Where the far piece starts, from the end of the edge.
      final middle = (world(far, g) + world(far, g + 1)) * 0.5;
      var x0 = (middle - end).dot(way) - width / 2;
      final both = (x0 + width - wide).abs() < snap && x0.abs() < snap;
      x0 = x0.abs() < snap
          ? 0
          : (x0 + width - wide).abs() < snap
          ? wide - width
          : tidy(x0);
      final ux = (c.x - a.x) / width, uy = (c.y - a.y) / width;
      CadVec3 place(CadVec3 v) {
        final dx = v.x - a.x, dy = v.y - a.y;
        var x = x0 + dx * ux + dy * uy;
        // Exactly as wide as the edge it is on.
        if (both && (x - width).abs() < snap / 2) x = wide;
        return CadVec3(x, dx * -uy + dy * ux);
      }

      var low = math.max(0.0, x0);
      var high = math.min(wide, x0 + (both ? wide : width));
      // The bend itself can be shorter than what it joins.
      final z0 = (b.origin + b.axis * b.from - end).dot(way);
      final z1 = (b.origin + b.axis * b.to - end).dot(way);
      final short = math.max(s.spacing * 5, t * 2);
      if (math.min(z0, z1) > low + short) low = tidy(math.min(z0, z1));
      if (math.max(z0, z1) < high - short) high = tidy(math.max(z0, z1));
      if (high - low < t) {
        unmade += _count(q, b);
        continue;
      }
      Loop turned(Loop l) => [
        for (final v in mapLoop(l, place))
          CadPolylineVertex(v.x - low, v.y, bulge: v.bulge),
      ];
      final shaped = turned([...far.outline.skip(g), ...far.outline.take(g)]);
      shaped[0] = CadPolylineVertex(shaped[0].x, 0);
      shaped[1] = CadPolylineVertex(shaped[1].x, 0, bulge: shaped[1].bulge);
      final top = shaped.fold(0.0, (y, v) => math.max(y, v.y));
      final angle = angles[b]!, r = radii[b]!;
      final plain =
          shaped.length == 4 &&
          shaped.every((v) => v.bulge == 0) &&
          shaped[0].x.abs() < 1e-6 &&
          shaped[3].x.abs() < 1e-3 &&
          (shaped[1].x - (high - low)).abs() < 1e-3 &&
          (shaped[2].x - shaped[1].x).abs() < 1e-3 &&
          (shaped[2].y - shaped[3].y).abs() < 1e-3;
      out.add(
        SheetFlange(
          edge: edgeOf(e),
          length: plain ? _even(top + _setback(angle, r)) : top,
          measure: plain ? FlangeLength.outside : FlangeLength.tangent,
          angle: angle,
          radius: r,
          down: b.inward(p).dot(p.normal) < 0,
          startInset: wide - high,
          endInset: low,
          relief: BendRelief.none,
          outline: plain ? null : shaped,
          holes: [for (final h in far.holes) turned(h)],
          flanges: _flanges(q, b, shapes, shaped, (e) => (e - g + m) % m),
        ),
      );
    }
    return out;
  }

  int _count(Plate p, Bend from) => bends.fold(1, (sum, b) {
    if (b == from || b.a != p && b.b != p) return sum;
    return sum + _count(b.other(p), b);
  });

  SheetFit _finish(
    SheetMetalPart part,
    Frame3 frame,
    double? measured,
    int apart,
  ) {
    final TriMesh mesh;
    try {
      mesh = part.mesh(tolerance: t * 0.02);
    } on SheetMetalException {
      throw const SheetFitException(SheetFitProblem.noPart);
    }
    final corners = Float64List(mesh.triangleCount * 9);
    for (var i = 0; i < mesh.triangleCount; i++) {
      final (a, b, c) = mesh.triangle(i);
      for (final (k, p) in [a, b, c].indexed) {
        corners[i * 9 + k * 3] = p.x;
        corners[i * 9 + k * 3 + 1] = p.y;
        corners[i * 9 + k * 3 + 2] = p.z;
      }
    }
    final limit = math.max(t * 1.5, off * 4);
    final grid = TriangleGrid(corners, limit);
    var at = frame;
    for (var turn = 0; turn < 6; turn++) {
      at = _nearer(at, grid, math.max(off * 2, t * 0.4));
    }
    final local = Float32List(s.length * 3);
    final pts = s.p;
    final aox = at.origin.x, aoy = at.origin.y, aoz = at.origin.z;
    final axx = at.x.x, axy = at.x.y, axz = at.x.z;
    final ayx = at.y.x, ayy = at.y.y, ayz = at.y.z;
    final azx = at.z.x, azy = at.z.y, azz = at.z.z;
    for (var o = 0; o < local.length; o += 3) {
      final dx = pts[o] - aox, dy = pts[o + 1] - aoy, dz = pts[o + 2] - aoz;
      local[o] = dx * axx + dy * axy + dz * axz;
      local[o + 1] = dx * ayx + dy * ayy + dz * ayz;
      local[o + 2] = dx * azx + dy * azy + dz * azz;
    }
    return SheetFit(
      part: part,
      frame: Frame3(at.origin + origin, at.x, at.y, at.z),
      thickness: measured,
      bends: [
        for (final b in bends)
          FittedBend(
            measuredAngle: b.angle,
            angle: angles[b]!,
            measuredRadius: b.radius,
            radius: radii[b]!,
            length: b.to - b.from,
          ),
      ],
      sideKnown: sideKnown,
      leftOut: apart + unmade,
      gaps: gaps,
      edgesSeen: edge == 0 ? 0 : edgeSeen / edge,
      deviation: ScanDeviation(grid.distances(local), limit),
    );
  }

  /// [at] moved so that the points within [most] of the part are nearer to
  /// it.
  Frame3 _nearer(Frame3 at, TriangleGrid grid, double most) {
    final m = List.generate(6, (_) => Float64List(7));
    final step = math.max(1, s.length ~/ 6000);
    var middle = CadVec3.zero, count = 0;
    for (var i = 0; i < s.length; i += step) {
      middle = middle + at.local(s.at(i));
      count++;
    }
    middle = middle * (1 / count);
    var used = 0;
    for (var i = 0; i < s.length; i += step) {
      final q = at.local(s.at(i));
      final hit = grid.nearest(q);
      if (hit == null || hit.distance.abs() > most) continue;
      // Edges only where they are faced.
      final d = (q - hit.point).dot(hit.normal);
      final r = (q - middle).cross(hit.normal);
      final row = [r.x, r.y, r.z, hit.normal.x, hit.normal.y, hit.normal.z];
      used++;
      for (var a = 0; a < 6; a++) {
        for (var b = 0; b < 6; b++) {
          m[a][b] += row[a] * row[b];
        }
        m[a][6] -= row[a] * d;
      }
    }
    if (used < 50) return at;
    // Held a little, so that a flat part doesn't slide along itself.
    for (var a = 0; a < 6; a++) {
      m[a][a] += used * 1e-4 + 1e-12;
    }
    for (var c = 0; c < 6; c++) {
      var p = c;
      for (var r = c + 1; r < 6; r++) {
        if (m[r][c].abs() > m[p][c].abs()) p = r;
      }
      final other = m[p];
      m[p] = m[c];
      m[c] = other;
      if (m[c][c].abs() < 1e-15) return at;
      for (var r = 0; r < 6; r++) {
        if (r == c) continue;
        final k = m[r][c] / m[c][c];
        for (var j = c; j < 7; j++) {
          m[r][j] -= k * m[c][j];
        }
      }
    }
    final v = [for (var i = 0; i < 6; i++) m[i][6] / m[i][i]];
    final turn = CadVec3(v[0], v[1], v[2]);
    final angle = turn.length;
    if (angle > 0.1) return at;
    // Points go this way, so the part goes the other.
    var move = Frame3(
      CadVec3(v[3], v[4], v[5]),
      Frame3.world.x,
      Frame3.world.y,
      Frame3.world.z,
    );
    if (angle > 1e-12) move = move.moveFrame(turnAbout(middle, turn, angle));
    return at.moveFrame(move.inverse);
  }
}

/// Points on the edges of a plate, by where they are.
class _Rim {
  _Rim(this.p, this.reach, this.least) {
    for (var i = 0; i < p.length; i += 2) {
      (cells[_key(p[i], p[i + 1])] ??= []).add(i);
    }
  }

  final List<double> p;
  final double reach;

  /// How many there should be along a length of one.
  final double least;
  final cells = <(int, int), List<int>>{};

  (int, int) _key(double x, double y) =>
      ((x / reach).floor(), (y / reach).floor());

  /// Those that have others near them.
  List<double> together() => [
    for (final MapEntry(key: (x, y), value: all) in cells.entries)
      if ([
            for (var i = x - 1; i <= x + 1; i++)
              for (var j = y - 1; j <= y + 1; j++) cells[(i, j)]?.length ?? 0,
          ].reduce((a, b) => a + b) >
          3)
        for (final k in all) ...[p[k], p[k + 1]],
  ];

  /// Whether there are enough of them near [q], on the line through it that
  /// is square to [nx], [ny].
  bool seen(Pt q, double nx, double ny) {
    final (x, y) = _key(q.x, q.y);
    var count = 0;
    for (var i = x - 1; i <= x + 1; i++) {
      for (var j = y - 1; j <= y + 1; j++) {
        for (final k in cells[(i, j)] ?? const <int>[]) {
          final dx = p[k] - q.x, dy = p[k + 1] - q.y;
          if ((dx * ny - dy * nx).abs() < reach &&
              (dx * nx + dy * ny).abs() < reach) {
            count++;
          }
        }
      }
    }
    return count >= math.max(3, least * reach * 2);
  }
}
