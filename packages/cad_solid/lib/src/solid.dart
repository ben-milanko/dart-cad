import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'surface.dart';

/// Why a solid couldn't be made. The [message] is in plain words, and the
/// solids that went in are unchanged.
class SolidException implements Exception {
  const SolidException(this.message);

  final String message;

  @override
  String toString() => 'SolidException: $message';
}

/// An axis-aligned box in space. Empty until something is added.
class Box3 {
  double _minX = double.infinity,
      _minY = double.infinity,
      _minZ = double.infinity;
  double _maxX = double.negativeInfinity,
      _maxY = double.negativeInfinity,
      _maxZ = double.negativeInfinity;

  CadVec3 get lo => CadVec3(_minX, _minY, _minZ);
  CadVec3 get hi => CadVec3(_maxX, _maxY, _maxZ);

  bool get isEmpty => _minX > _maxX;

  double get diagonal {
    if (_minX > _maxX) return 0;
    final dx = _maxX - _minX, dy = _maxY - _minY, dz = _maxZ - _minZ;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }

  CadVec3 get center => CadVec3(
    (_minX + _maxX) * 0.5,
    (_minY + _maxY) * 0.5,
    (_minZ + _maxZ) * 0.5,
  );

  void add(CadVec3 p, [double margin = 0]) {
    final lx = p.x - margin, ly = p.y - margin, lz = p.z - margin;
    final hx = p.x + margin, hy = p.y + margin, hz = p.z + margin;
    if (lx < _minX) _minX = lx;
    if (ly < _minY) _minY = ly;
    if (lz < _minZ) _minZ = lz;
    if (hx > _maxX) _maxX = hx;
    if (hy > _maxY) _maxY = hy;
    if (hz > _maxZ) _maxZ = hz;
  }

  void addBox(Box3 o) {
    if (o._minX > o._maxX) return;
    if (o._minX < _minX) _minX = o._minX;
    if (o._minY < _minY) _minY = o._minY;
    if (o._minZ < _minZ) _minZ = o._minZ;
    if (o._maxX > _maxX) _maxX = o._maxX;
    if (o._maxY > _maxY) _maxY = o._maxY;
    if (o._maxZ > _maxZ) _maxZ = o._maxZ;
  }

  bool contains(CadVec3 p, [double margin = 0]) =>
      p.x >= _minX - margin &&
      p.y >= _minY - margin &&
      p.z >= _minZ - margin &&
      p.x <= _maxX + margin &&
      p.y <= _maxY + margin &&
      p.z <= _maxZ + margin;

  bool touches(Box3 o, [double margin = 0]) =>
      _minX <= o._maxX + margin &&
      _minY <= o._maxY + margin &&
      _minZ <= o._maxZ + margin &&
      _maxX >= o._minX - margin &&
      _maxY >= o._minY - margin &&
      _maxZ >= o._minZ - margin;
}

/// A corner of a solid.
class SolidVertex {
  SolidVertex(this.point);

  final CadVec3 point;
}

/// A piece of a curve between two corners. Edges never close on
/// themselves: a full circle is two of them.
class SolidEdge {
  SolidEdge(this.curve, this.from, this.to, this.start, this.end)
    : assert(from < to);

  /// The straight edge between two corners.
  factory SolidEdge.line(SolidVertex start, SolidVertex end) {
    final d = end.point - start.point;
    return SolidEdge(
      LineCurve(start.point, d.normalized()),
      0,
      d.length,
      start,
      end,
    );
  }

  final Curve3 curve;

  /// Parameters of the ends on [curve].
  final double from, to;

  final SolidVertex start, end;

  /// The point a [fraction] of the way along.
  CadVec3 at(double fraction) => curve.at(from + (to - from) * fraction);

  CadVec3 get middle => at(0.5);

  /// Fractions of the way along, from 0 to 1, between which the curve does
  /// nothing much: at least [pieces] steps, and more of them where a free
  /// curve changes pace.
  List<double> fractions(int pieces) => switch (curve) {
    SplineCurve(:final spline) => [
      for (final t in spline.samples(from, to, least: pieces))
        (t - from) / (to - from),
    ],
    _ => [for (var i = 0; i <= pieces; i++) i / pieces],
  };

  /// Parameter of the point on this edge nearest [p].
  double nearest(CadVec3 p) {
    var t = curve.nearest(p);
    final period = curve.period;
    if (period != null) {
      // The turn that puts t in the edge, or closest to it.
      final mid = (from + to) / 2;
      t -= period * ((t - mid) / period).round();
    }
    if (t >= from && t <= to) return t;
    if (period == null && curve is LineCurve) return t < from ? from : to;
    return (start.point - p).length < (end.point - p).length ? from : to;
  }

  double distance(CadVec3 p) => (curve.at(nearest(p)) - p).length;

  /// A box around the edge.
  late final Box3 bounds = () {
    final box = Box3()
      ..add(start.point)
      ..add(end.point);
    if (curve is LineCurve) return box;
    final stops = fractions(16);
    var bulge = 0.0;
    var last = at(0);
    for (var i = 1; i < stops.length; i++) {
      final p = at(stops[i]), m = at((stops[i - 1] + stops[i]) / 2);
      bulge = math.max(bulge, (m - (last + p) * 0.5).length);
      box.add(p);
      last = p;
    }
    return Box3()
      ..add(box.lo, 2 * bulge)
      ..add(box.hi, 2 * bulge);
  }();
}

/// An edge as one face's outline runs along it.
class EdgeUse {
  const EdgeUse(this.edge, {this.reversed = false});

  final SolidEdge edge;
  final bool reversed;

  SolidVertex get start => reversed ? edge.end : edge.start;
  SolidVertex get end => reversed ? edge.start : edge.end;

  /// The point a [fraction] of the way along, in this direction.
  CadVec3 at(double fraction) => edge.at(reversed ? 1 - fraction : fraction);

  EdgeUse get opposite => EdgeUse(edge, reversed: !reversed);
}

/// A closed chain of edges, each starting where the one before ends.
typedef EdgeLoop = List<EdgeUse>;

/// Where a point is relative to a face or solid.
enum Containment { inside, boundary, outside }

/// A bounded part of a surface.
class SolidFace {
  SolidFace(this.surface, this.loops, {this.reversed = false});

  final Surface surface;

  /// The outline, counter-clockwise seen from outside the solid, followed by
  /// any holes, clockwise.
  final List<EdgeLoop> loops;

  /// Whether the outside is on the side away from the surface's normal.
  final bool reversed;

  Iterable<EdgeUse> get uses => loops.expand((l) => l);

  /// Unit normal out of the solid at [p].
  CadVec3 normal(CadVec3 p) =>
      reversed ? surface.normal(p) * -1 : surface.normal(p);

  /// The surface's chart, mirrored if need be so that it always shows the
  /// face from outside.
  CadVec3 toChart(CadVec3 p) {
    final q = surface.toChart(p);
    return reversed ? CadVec3(q.x, -q.y) : q;
  }

  CadVec3 fromChart(CadVec3 q) =>
      surface.fromChart(reversed ? CadVec3(q.x, -q.y) : q);

  /// The same surface area facing the other way.
  SolidFace flipped() => SolidFace(surface, [
    for (final l in loops) [for (final u in l.reversed) u.opposite],
  ], reversed: !reversed);

  late final Box3 bounds = () {
    final box = Box3();
    for (final u in uses) {
      box.addBox(u.edge.bounds);
    }
    if (surface is PlaneSurface) return box;
    // A curved face can reach outside its outline by at most the bulge of
    // its surface over the outline's box, so walk its chart.
    var lo = const CadVec3(double.infinity, double.infinity);
    var hi = const CadVec3(double.negativeInfinity, double.negativeInfinity);
    for (final l in outline) {
      for (final s in l) {
        lo = CadVec3(math.min(lo.x, s.a.x), math.min(lo.y, s.a.y));
        hi = CadVec3(math.max(hi.x, s.a.x), math.max(hi.y, s.a.y));
      }
    }
    const n = 12;
    CadVec3 at(double i, double j) => fromChart(
      CadVec3(lo.x + (hi.x - lo.x) * i / n, lo.y + (hi.y - lo.y) * j / n),
    );
    final curved = Box3()..addBox(box);
    var bulge = 0.0;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final a = at(i + 0, j + 0), c = at(i + 1, j + 1);
        final m = at(i + 0.5, j + 0.5);
        bulge = math.max(bulge, (m - (a + c) * 0.5).length);
        curved
          ..add(a)
          ..add(c);
      }
    }
    return Box3()
      ..add(curved.lo, 2 * bulge)
      ..add(curved.hi, 2 * bulge);
  }();

  /// The loops as chart segments, straight or nearly so.
  late final List<List<ChartSegment>> outline = [
    for (final l in loops) [for (final u in l) ...chartSegments(u, toChart)],
  ];

  /// Whether the chart point [q] is within the loops. Exact up to the
  /// outline itself, where the answer is arbitrary.
  bool chartContains(CadVec3 q) {
    var turns = 0.0;
    for (final l in outline) {
      for (final s in l) {
        turns += s.angleFrom(q, toChart);
      }
    }
    return turns > math.pi;
  }

  /// Where [p] is in this face. Points further than [tolerance] from the
  /// surface are outside.
  Containment locate(CadVec3 p, double tolerance) {
    if (!bounds.contains(p, tolerance)) return Containment.outside;
    if (surface.distance(p).abs() > tolerance) return Containment.outside;
    for (final u in uses) {
      if (u.edge.bounds.contains(p, tolerance) &&
          u.edge.distance(p) <= tolerance) {
        return Containment.boundary;
      }
    }
    return chartContains(toChart(p)) ? Containment.inside : Containment.outside;
  }

  SolidFace _moved(Frame3 m, SolidEdge Function(SolidEdge) edge) =>
      SolidFace(surface.moved(m), [
        for (final l in loops)
          [for (final u in l) EdgeUse(edge(u.edge), reversed: u.reversed)],
      ], reversed: reversed);
}

/// Part of a face's outline in its chart, close to the straight line from
/// [a] to [b].
class ChartSegment {
  ChartSegment(this.use, this.f0, this.f1, this.a, this.b, this.sag);

  final EdgeUse use;

  /// Fractions of [use] at the ends.
  final double f0, f1;

  final CadVec3 a, b;

  /// Upper estimate of how far the curve leaves the straight line.
  final double sag;

  /// The angle this segment covers seen from [q], which must not be on it.
  double angleFrom(
    CadVec3 q,
    CadVec3 Function(CadVec3) chart, [
    int depth = 0,
  ]) {
    final ux = a.x - q.x, uy = a.y - q.y;
    final vx = b.x - q.x, vy = b.y - q.y;
    if (sag > 0 && depth < 40) {
      final dx = b.x - a.x, dy = b.y - a.y;
      final l = dx * dx + dy * dy;
      var k = l == 0 ? 0.0 : -(ux * dx + uy * dy) / l;
      if (k < 0) {
        k = 0;
      } else if (k > 1) {
        k = 1;
      }
      final rx = ux + dx * k, ry = uy + dy * k;
      if (rx * rx + ry * ry <= 4 * sag * sag) {
        final fm = (f0 + f1) / 2, m = chart(use.at(fm));
        final mx = m.x - (a.x + b.x) * 0.5, my = m.y - (a.y + b.y) * 0.5;
        final s = math.sqrt(mx * mx + my * my);
        // Halving a smooth curve leaves a quarter of the sag.
        final half = math.max(sag / 4, s * 0.4) * 1.05;
        return ChartSegment(
              use,
              f0,
              fm,
              a,
              m,
              half,
            ).angleFrom(q, chart, depth + 1) +
            ChartSegment(
              use,
              fm,
              f1,
              m,
              b,
              half,
            ).angleFrom(q, chart, depth + 1);
      }
    }
    return math.atan2(ux * vy - uy * vx, ux * vx + uy * vy);
  }
}

/// [use] in a face's chart. Curves that turn get several segments.
List<ChartSegment> chartSegments(
  EdgeUse use,
  CadVec3 Function(CadVec3) chart, {
  int pieces = 12,
}) {
  final a = chart(use.at(0)), b = chart(use.at(1));
  double off(CadVec3 p, CadVec3 a, CadVec3 b) => (p - (a + b) * 0.5).length;
  // Straight in the chart, which lines on planes and cylinders are?
  final size = (b - a).length;
  if (use.edge.curve is LineCurve) {
    final d = b - a, m = chart(use.at(0.5)) - a;
    final q = chart(use.at(0.25)) - a;
    double side(CadVec3 v) => (d.x * v.y - d.y * v.x).abs();
    if (side(m) <= 1e-12 * size * size && side(q) <= 1e-12 * size * size) {
      return [ChartSegment(use, 0, 1, a, b, 0)];
    }
  }
  var stops = use.edge.fractions(pieces);
  if (use.reversed) stops = [for (final s in stops.reversed) 1 - s];
  final n = stops.length - 1;
  final pts = [a, for (var i = 1; i < n; i++) chart(use.at(stops[i])), b];
  return [
    for (var i = 0; i < n; i++)
      ChartSegment(
        use,
        stops[i],
        stops[i + 1],
        pts[i],
        pts[i + 1],
        1.5 *
                off(
                  chart(use.at((stops[i] + stops[i + 1]) / 2)),
                  pts[i],
                  pts[i + 1],
                ) +
            1e-14 * size,
      ),
  ];
}

/// A connected, closed skin: the outside of a lump or the wall of a void
/// within it.
class SolidShell {
  SolidShell(this.faces);

  final List<SolidFace> faces;

  Set<SolidEdge> get edges => {
    for (final f in faces)
      for (final u in f.uses) u.edge,
  };
}

/// One connected piece of material.
class SolidLump {
  SolidLump(this.outer, [this.voids = const []]);

  final SolidShell outer;
  final List<SolidShell> voids;

  Iterable<SolidShell> get shells => [outer, ...voids];
}

/// A solid body with exact faces: planes, cylinders, cones, spheres, tori,
/// the straight-lined sides of lofts, free curves moved straight or turned
/// about an axis, and free surfaces, as of sweeps and smooth lofts. It can be
/// in several separate lumps, and has none when empty.
class Solid {
  Solid(this.lumps);

  static final empty = Solid(const []);

  final List<SolidLump> lumps;

  bool get isEmpty => lumps.isEmpty;

  late final List<SolidFace> faces = [
    for (final l in lumps)
      for (final s in l.shells) ...s.faces,
  ];

  late final Set<SolidEdge> edges = {
    for (final f in faces)
      for (final u in f.uses) u.edge,
  };

  /// Edges where one face runs smoothly into the next, such as between the
  /// two halves of a cylinder's side.
  late final Set<SolidEdge> seams = () {
    final around = <SolidEdge, List<SolidFace>>{};
    for (final f in faces) {
      for (final u in f.uses) {
        (around[u.edge] ??= []).add(f);
      }
    }
    bool smooth(SolidEdge e, SolidFace a, SolidFace b) {
      final p = e.middle;
      return a.normal(p).dot(b.normal(p)) > 1 - 1e-6;
    }

    return {
      for (final MapEntry(key: e, value: beside) in around.entries)
        if (beside.length == 2 && smooth(e, beside[0], beside[1])) e,
    };
  }();

  late final Set<SolidVertex> vertices = {
    for (final e in edges) ...[e.start, e.end],
  };

  late final Box3 bounds = () {
    final box = Box3();
    for (final f in faces) {
      box.addBox(f.bounds);
    }
    return box;
  }();

  /// This solid turned and shifted by [m], which takes the world's axes to
  /// its own.
  Solid moved(Frame3 m) {
    final corners = <SolidVertex, SolidVertex>{};
    final edges = <SolidEdge, SolidEdge>{};
    SolidVertex corner(SolidVertex v) =>
        corners[v] ??= SolidVertex(m.movePoint(v.point));
    SolidEdge edge(SolidEdge e) => edges[e] ??= SolidEdge(
      e.curve.moved(m),
      e.from,
      e.to,
      corner(e.start),
      corner(e.end),
    );
    SolidShell shell(SolidShell s) =>
        SolidShell([for (final f in s.faces) f._moved(m, edge)]);
    return Solid([
      for (final l in lumps)
        SolidLump(shell(l.outer), [for (final v in l.voids) shell(v)]),
    ]);
  }

  /// Where [p] is relative to the solid, with points within [tolerance] of
  /// a face on the boundary.
  Containment locate(CadVec3 p, {double tolerance = 1e-7}) {
    if (!bounds.contains(p, tolerance)) return Containment.outside;
    for (final f in faces) {
      if (f.locate(p, tolerance) != Containment.outside) {
        return Containment.boundary;
      }
    }
    switch (enclosure(p, tolerance: tolerance)) {
      case 0:
        return Containment.outside;
      case 1:
        return Containment.inside;
      default:
        throw const SolidException(
          'Could not tell whether a point is inside the solid.',
        );
    }
  }

  /// How many times the faces go around [p], which must not be on one: 1
  /// inside, 0 outside, and -1 inside faces that are all turned inwards.
  /// Null when it can't be told.
  int? enclosure(CadVec3 p, {double tolerance = 0}) {
    // Count the faces a ray leaves and enters through. A ray that grazes
    // one or meets an edge says nothing, so take another.
    final far = bounds.diagonal + (p - bounds.center).length;
    for (final d in _rays) {
      final sum = _crossings(p, d.normalized(), far, tolerance);
      if (sum != null) return sum;
    }
    return null;
  }

  /// Exits less entries along a ray, or null when it isn't clear.
  int? _crossings(CadVec3 p, CadVec3 d, double far, double tolerance) {
    // Room for rounding, so that no hit is lost between two faces.
    final slack = math.max(tolerance, 1e-10 * far + 1e-13 * p.length);
    var sum = 0;
    for (final f in faces) {
      final range = _rayRange(f.bounds, p, d, slack);
      if (range == null) continue;
      final hits = lineHits(f.surface, p, d, range.$1, range.$2);
      if (hits == null) return null;
      for (final t in hits) {
        if (t <= 0) continue;
        final q = p + d * t;
        switch (f.locate(q, slack)) {
          case Containment.outside:
            continue;
          case Containment.boundary:
            return null;
          case Containment.inside:
            final c = f.normal(q).dot(d);
            if (c.abs() < 1e-5) return null;
            sum += c > 0 ? 1 : -1;
        }
      }
    }
    return sum;
  }

  static const _rays = [
    CadVec3(0.5377, 0.2713, 0.7983),
    CadVec3(-0.7124, 0.6291, 0.3109),
    CadVec3(0.1871, -0.8637, 0.4681),
    CadVec3(-0.4219, -0.3361, -0.8421),
    CadVec3(0.9011, 0.1487, -0.4073),
    CadVec3(-0.2093, 0.9417, -0.2633),
    CadVec3(0.6551, -0.5923, -0.4689),
    CadVec3(-0.8893, -0.2917, 0.3527),
    CadVec3(0.3343, 0.7211, 0.6067),
    CadVec3(-0.0619, 0.3643, -0.9293),
    CadVec3(0.8117, -0.4549, 0.3671),
    CadVec3(-0.5741, 0.0833, 0.8147),
  ];

  /// What is wrong with the solid's structure; empty when it is sound.
  /// Every edge must join two faces that run along it in opposite
  /// directions, and every corner must be where its curves and surfaces are,
  /// within [tolerance] or else a fraction of the solid's size.
  List<String> problems({double? tolerance}) {
    tolerance ??= 5e-7 * bounds.diagonal;
    final out = <String>[];
    final uses = <SolidEdge, List<bool>>{};
    for (final f in faces) {
      for (final l in f.loops) {
        if (l.isEmpty) out.add('A face has an empty outline.');
        for (var i = 0; i < l.length; i++) {
          (uses[l[i].edge] ??= []).add(l[i].reversed);
          if (l[i].end != l[(i + 1) % l.length].start) {
            out.add('A face has an outline that does not close.');
          }
          for (final k in const [0.0, 0.3, 0.5, 0.7, 1.0]) {
            final off = f.surface.distance(l[i].at(k)).abs();
            if (off > tolerance) out.add('An edge is $off off its face.');
          }
        }
      }
      if (f.outline.isNotEmpty) {
        double area(List<ChartSegment> l) =>
            l.fold(0, (s, e) => s + (e.a.x * e.b.y - e.b.x * e.a.y) / 2);
        final areas = f.outline.map(area).toList();
        if (areas.first <= 0 || areas.skip(1).any((a) => a >= 0)) {
          out.add('A face has an outline that runs the wrong way.');
        }
      }
    }
    for (final MapEntry(key: e, value: u) in uses.entries) {
      if (u.length != 2 || u[0] == u[1]) {
        out.add('An edge does not join two faces.');
      }
      if ((e.curve.at(e.from) - e.start.point).length > tolerance ||
          (e.curve.at(e.to) - e.end.point).length > tolerance) {
        out.add('An edge does not end at its corners.');
      }
    }
    return out;
  }
}

/// The stretch of a ray within [margin] of a box, if any.
(double, double)? _rayRange(Box3 b, CadVec3 p, CadVec3 d, double margin) {
  var lo = 0.0, hi = double.infinity;
  if (d.x == 0) {
    if (p.x < b._minX - margin || p.x > b._maxX + margin) return null;
  } else {
    final inv = 1.0 / d.x;
    final s = (b._minX - margin - p.x) * inv;
    final t = (b._maxX + margin - p.x) * inv;
    final mn = s < t ? s : t, mx = s < t ? t : s;
    if (mn > lo) lo = mn;
    if (mx < hi) hi = mx;
    if (lo > hi) return null;
  }
  if (d.y == 0) {
    if (p.y < b._minY - margin || p.y > b._maxY + margin) return null;
  } else {
    final inv = 1.0 / d.y;
    final s = (b._minY - margin - p.y) * inv;
    final t = (b._maxY + margin - p.y) * inv;
    final mn = s < t ? s : t, mx = s < t ? t : s;
    if (mn > lo) lo = mn;
    if (mx < hi) hi = mx;
    if (lo > hi) return null;
  }
  if (d.z == 0) {
    if (p.z < b._minZ - margin || p.z > b._maxZ + margin) return null;
  } else {
    final inv = 1.0 / d.z;
    final s = (b._minZ - margin - p.z) * inv;
    final t = (b._maxZ + margin - p.z) * inv;
    final mn = s < t ? s : t, mx = s < t ? t : s;
    if (mn > lo) lo = mn;
    if (mx < hi) hi = mx;
    if (lo > hi) return null;
  }
  return (lo, hi);
}

/// Distances from [p] along the unit vector [d], between [from] and [to],
/// where the line crosses [s]. Null when it runs along the surface or
/// touches it without a clear crossing.
List<double>? lineHits(
  Surface s,
  CadVec3 p,
  CadVec3 d,
  double from,
  double to,
) {
  final far = math.max(from.abs(), to.abs());
  if (s is PlaneSurface) {
    final c = d.dot(s.frame.z);
    if (c.abs() < 1e-9) {
      return s.distance(p).abs() < 1e-9 * far ? null : const [];
    }
    final t = -s.distance(p) / c;
    return t >= from && t <= to ? [t] : const [];
  }
  if (s is CylinderSurface) {
    final f = s.frame;
    final rel = p - f.origin;
    final rx = rel.dot(f.x), ry = rel.dot(f.y);
    final dx = d.dot(f.x), dy = d.dot(f.y);
    final qa = dx * dx + dy * dy;
    final r = s.radius;
    final band = 1e-7 * (r + far);
    if (qa > 1e-18) {
      final qb = rx * dx + ry * dy;
      final r2 = rx * rx + ry * ry;
      final rMin2 = r2 - qb * qb / qa;
      final rMin = rMin2 <= 0 ? 0.0 : math.sqrt(rMin2);
      if (rMin > r + band) return const [];
      if (rMin < r - band) {
        final disc = qb * qb - qa * (r2 - r * r);
        if (disc > 0) {
          final sq = math.sqrt(disc);
          final t1 = (-qb - sq) / qa, t2 = (-qb + sq) / qa;
          if (t1 >= from && t1 <= to) {
            return t2 >= from && t2 <= to ? [t1, t2] : [t1];
          }
          return t2 >= from && t2 <= to ? [t2] : const [];
        }
      }
    } else {
      final dist = math.sqrt(rx * rx + ry * ry) - r;
      if (dist.abs() > band) return const [];
    }
  } else if (s is SphereSurface) {
    final rel = p - s.frame.origin;
    final qa = d.dot(d);
    final qb = rel.dot(d);
    final r2 = rel.dot(rel);
    final r = s.radius;
    final band = 1e-7 * (r + far);
    final rMin2 = r2 - qb * qb / qa;
    final rMin = rMin2 <= 0 ? 0.0 : math.sqrt(rMin2);
    if (rMin > r + band) return const [];
    if (rMin < r - band) {
      final disc = qb * qb - qa * (r2 - r * r);
      if (disc > 0) {
        final sq = math.sqrt(disc);
        final t1 = (-qb - sq) / qa, t2 = (-qb + sq) / qa;
        if (t1 >= from && t1 <= to) {
          return t2 >= from && t2 <= to ? [t1, t2] : [t1];
        }
        return t2 >= from && t2 <= to ? [t2] : const [];
      }
    }
  }
  final roots = functionRoots(
    (t) => s.distance(p + d * t),
    from,
    to,
    1e-11 * far,
  );
  // Starting on the surface is no touch: whether that is on a face is up to
  // the caller.
  if (roots == null ||
      roots.any((r) => r.touching && r.at - from > 1e-9 * far)) {
    return null;
  }
  return [for (final r in roots) r.at];
}

/// Where a function is zero. [touching] roots don't change its sign.
typedef Root = ({double at, bool touching});

/// The roots of the smooth function [f] between [from] and [to], in order,
/// including where it comes within [zero] of 0 and turns back. Null when it
/// is that small all along.
List<Root>? functionRoots(
  double Function(double) f,
  double from,
  double to,
  double zero, {
  int samples = 48,
}) {
  final n = samples;
  final step = (to - from) / n;
  double at(int i) => i == n ? to : from + step * i;
  final v = [for (var i = 0; i <= n; i++) f(at(i))];
  if (v.every((x) => x.abs() <= zero) &&
      List.generate(
        n,
        (i) => f(at(i) + step / 2),
      ).every((x) => x.abs() <= zero)) {
    return null;
  }
  final out = <Root>[];
  void add(double t, bool touching) {
    // Two roots with next to nothing between them are one touch.
    if (out.isNotEmpty) {
      final last = out.last.at;
      if ((t - last).abs() <= 1e-12 * (to - from)) {
        out.last = (at: last, touching: out.last.touching && touching);
        return;
      }
      if (t - last < 2.5 * step &&
          [
            0.25,
            0.5,
            0.75,
          ].every((k) => f(last + (t - last) * k).abs() <= zero)) {
        out.last = (
          at: (last + t) / 2,
          touching: out.last.touching == touching,
        );
        return;
      }
    }
    out.add((at: t, touching: touching));
  }

  double cross(double a, double fa, double b, double fb) {
    // Bisection with a secant step whenever that stays well inside.
    for (var i = 0; i < 100 && b - a > 1e-15 * (a.abs() + b.abs()); i++) {
      var m = (a + b) / 2;
      if (i.isEven && fa != fb) {
        final s = a - fa * (b - a) / (fb - fa);
        final edge = (b - a) * 1e-3;
        if (s > a && s < b) m = s.clamp(a + edge * 1e-3, b - edge * 1e-3);
      }
      final fm = f(m);
      if (fm == 0) return m;
      if (fa < 0 == fm < 0) {
        a = m;
        fa = fm;
      } else {
        b = m;
        fb = fm;
      }
    }
    return (a + b) / 2;
  }

  /// The least |f| within a, b, where [sign] is f's sign there.
  double lowest(double a, double b, double sign) {
    const g = 0.6180339887498949;
    var c = b - g * (b - a), d = a + g * (b - a);
    var fc = f(c) * sign, fd = f(d) * sign;
    for (var i = 0; i < 60 && b - a > 1e-10 * step; i++) {
      if (fc < 0) return c;
      if (fd < 0) return d;
      if (fc < fd) {
        b = d;
        d = c;
        fd = fc;
        c = b - g * (b - a);
        fc = f(c) * sign;
      } else {
        a = c;
        c = d;
        fc = fd;
        d = a + g * (b - a);
        fd = f(d) * sign;
      }
    }
    return (a + b) / 2;
  }

  if (v[0].abs() <= zero) add(from, v[0].sign == v[1].sign);
  for (var i = 0; i <= n; i++) {
    // A dip towards zero that may touch or cross it between samples, also
    // right after the start or before the end.
    final p = math.max(i - 1, 0), q = math.min(i + 1, n);
    final s = v[i].sign, m = v[i].abs();
    if (m <= v[p].abs() &&
        m <= v[q].abs() &&
        v[p].sign == s &&
        v[q].sign == s) {
      final t = lowest(at(p), at(q), s);
      final ft = f(t);
      if (ft * s < 0) {
        final j = t > at(i) ? i : i - 1;
        add(cross(at(j), v[j], t, ft), false);
        add(cross(t, ft, at(j + 1), v[j + 1]), false);
      } else if (ft.abs() <= zero &&
          t - from > 1e-6 * step &&
          to - t > 1e-6 * step) {
        add(t, true);
      }
      continue;
    }
    if (i < n) {
      if (v[i] == 0) {
        if (i > 0) add(at(i), v[i - 1].sign == v[i + 1].sign);
      } else if (v[i + 1] != 0 && v[i].sign != v[i + 1].sign) {
        add(cross(at(i), v[i], at(i + 1), v[i + 1]), false);
      }
    }
  }
  if (v[n].abs() <= zero) add(to, v[n].sign == v[n - 1].sign);
  return out;
}
