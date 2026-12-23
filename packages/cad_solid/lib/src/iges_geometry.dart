import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'iges_file.dart';
import 'step_surface.dart';
import 'surface.dart';

/// How the coordinates of an entity become those of the drawing: along three
/// vectors that are square to each other and as long, plus a move.
class IgesPlace {
  const IgesPlace(this.x, this.y, this.z, this.move);

  IgesPlace.scaled(double k)
    : this(CadVec3(k, 0, 0), CadVec3(0, k, 0), CadVec3(0, 0, k), CadVec3.zero);

  final CadVec3 x, y, z, move;

  double get scale => z.length;

  CadVec3 vector(CadVec3 v) => x * v.x + y * v.y + z * v.z;
  CadVec3 point(CadVec3 p) => vector(p) + move;

  /// First [inner], then this.
  IgesPlace after(IgesPlace inner) => IgesPlace(
    vector(inner.x),
    vector(inner.y),
    vector(inner.z),
    point(inner.move),
  );

  /// As a motion, for one that doesn't mirror.
  Frame3 get frame {
    final k = 1 / scale;
    return Frame3(move, x * k, y * k, z * k);
  }

  bool get isMirrored => x.cross(y).dot(z) < 0;
}

/// A stretch of a curve, from parameter [from] up to [to], or [backwards].
class IgesPiece {
  const IgesPiece(this.curve, this.from, this.to, {this.backwards = false});

  final Curve3 curve;
  final double from, to;
  final bool backwards;

  CadVec3 get start => curve.at(backwards ? to : from);
  CadVec3 get end => curve.at(backwards ? from : to);

  IgesPiece get opposite => IgesPiece(curve, from, to, backwards: !backwards);

  bool get isPoint =>
      (start - end).length < 1e-9 &&
      (curve.at((from + to) / 2) - start).length < 1e-9;
}

/// A chain of curves turned round.
List<IgesPiece> oppositeOf(List<IgesPiece> chain) => [
  for (final p in chain.reversed) p.opposite,
];

/// A surface and how the file sees it.
class IgesSurface {
  IgesSurface(this.surface, {this.flipped = false, this.edge, this.onto});

  final StepSurface surface;

  /// Whether the file's normal points the other way.
  final bool flipped;

  /// The outline that it has by itself, to the left seen against the normal
  /// of [surface]. Null for one that goes on forever.
  final List<IgesPiece>? edge;

  /// The point at the file's own parameters. Null when that isn't known.
  final CadVec3 Function(double u, double v)? onto;
}

/// Reads the curves and surfaces of an IGES file.
class IgesGeometry {
  IgesGeometry(this.file, this.miss);

  final IgesFile file;

  /// Told of what can't be read.
  final void Function(IgesEntity e) miss;

  static CadVec3 _triple(IgesEntity e, int i) =>
      CadVec3(e.number(i), e.number(i + 1), e.number(i + 2));

  /// Where [e] is, being in something that is at [outer].
  IgesPlace placeOf(IgesEntity e, IgesPlace outer) =>
      placeBy(file.one(e.matrix), outer);

  /// Where the matrix [m] moves what is in something that is at [outer].
  IgesPlace placeBy(IgesEntity m, IgesPlace outer, [int depth = 0]) {
    if (m.type != 124 || depth > 10) return outer;
    final own = IgesPlace(
      CadVec3(m.number(0), m.number(4), m.number(8)),
      CadVec3(m.number(1), m.number(5), m.number(9)),
      CadVec3(m.number(2), m.number(6), m.number(10)),
      CadVec3(m.number(3), m.number(7), m.number(11)),
    );
    if (own.x.cross(own.y).length < 1e-9 || own.scale < 1e-9) return outer;
    return placeBy(file.one(m.matrix), outer, depth + 1).after(own);
  }

  CadVec3 pointOf(IgesEntity e, IgesPlace outer) =>
      placeOf(e, outer).point(_triple(e, 0));

  CadVec3? _direction(IgesEntity e, IgesPlace outer) {
    if (e.type != 123) return null;
    final d = placeOf(e, outer).vector(_triple(e, 0));
    return d.length > 0 ? d.normalized() : null;
  }

  // Curves.

  /// The curve [e], none of it when it can't be read.
  List<IgesPiece> curve(IgesEntity e, IgesPlace outer, [int depth = 0]) {
    final place = placeOf(e, outer);
    final List<IgesPiece> out;
    switch (e.type) {
      case 100:
        out = _arc(e, place);
      case 102 when depth < 10:
        out = [
          for (var i = 1; i <= e.count(0, 1); i++)
            ...curve(file.one(e[i]), place, depth + 1),
        ];
      case 104:
        out = _conic(e, place);
      case 106:
        out = _path(e, place);
      case 110:
        out = [?line(place.point(_triple(e, 0)), place.point(_triple(e, 3)))];
      case 112:
        out = _cubics(e, place);
      case 126:
        out = _spline(e, place);
      default:
        out = const [];
    }
    if (out.isEmpty) miss(e);
    return out;
  }

  static IgesPiece? line(CadVec3 a, CadVec3 b) {
    final d = b - a;
    return d.length < 1e-12
        ? null
        : IgesPiece(LineCurve(a, d.normalized()), 0, d.length);
  }

  List<IgesPiece> _arc(IgesEntity e, IgesPlace place) {
    final c = CadVec3(e.number(1), e.number(2), e.number(0));
    final a = CadVec3(e.number(3), e.number(4), c.z) - c;
    final b = CadVec3(e.number(5), e.number(6), c.z) - c;
    if (a.length == 0) return const [];
    final from = math.atan2(a.y, a.x);
    var to = math.atan2(b.y, b.x);
    // Ending where it starts, it is a whole circle.
    if (to <= from + 1e-9) to += 2 * math.pi;
    return [
      IgesPiece(
        EllipseCurve.circle(
          place.point(c),
          place.x.normalized(),
          place.y.normalized(),
          a.length * place.scale,
        ),
        from,
        to,
      ),
    ];
  }

  List<IgesPiece> _conic(IgesEntity e, IgesPlace place) {
    final [a, b, c, d, f, g] = [for (var i = 0; i < 6; i++) e.number(i)];
    final z = e.number(6);
    final p = CadVec3(e.number(7), e.number(8), z);
    final q = CadVec3(e.number(9), e.number(10), z);
    if (b * b - 4 * a * c < -1e-9 * (a * a + c * c)) {
      // Those of the file are along the axes, and moved by a matrix.
      if (b != 0) return const [];
      final o = CadVec3(-d / (2 * a), -f / (2 * c), z);
      final r = a * o.x * o.x + c * o.y * o.y - g;
      final s = r / a, t = r / c;
      if (!(s > 0 && t > 0)) return const [];
      final rx = math.sqrt(s), ry = math.sqrt(t);
      double turn(CadVec3 p) => math.atan2((p.y - o.y) / ry, (p.x - o.x) / rx);
      final from = turn(p);
      var to = turn(q);
      if (to <= from + 1e-9) to += 2 * math.pi;
      return [
        IgesPiece(
          EllipseCurve(
            place.point(o),
            place.x.normalized(),
            place.y.normalized(),
            rx * place.scale,
            ry * place.scale,
          ),
          from,
          to,
        ),
      ];
    }
    // Part of a parabola or hyperbola: between two tangents, drawn to where
    // they meet as far as the curve says.
    (double, double, double) tangent(CadVec3 p) {
      final u = 2 * a * p.x + b * p.y + d, v = b * p.x + 2 * c * p.y + f;
      return (u, v, u * p.x + v * p.y);
    }

    final (u1, v1, w1) = tangent(p);
    final (u2, v2, w2) = tangent(q);
    final cross = u1 * v2 - u2 * v1;
    if (cross.abs() < 1e-12) return const [];
    final pole = CadVec3(
      (w1 * v2 - w2 * v1) / cross,
      (u1 * w2 - u2 * w1) / cross,
      z,
    );
    final m = (p + q) * 0.5, n = pole - m;
    double value(CadVec3 p) =>
        a * p.x * p.x + b * p.x * p.y + c * p.y * p.y + d * p.x + f * p.y + g;
    // Along the line from the middle to there it changes sign once.
    var low = 0.0, high = 1.0;
    final sign = value(m).sign;
    if (sign == value(pole).sign) return const [];
    for (var i = 0; i < 60; i++) {
      final t = (low + high) / 2;
      value(m + n * t).sign == sign ? low = t : high = t;
    }
    final s = BSpline.conic(
      place.point(p),
      place.point(pole),
      place.point(q),
      low / (1 - low),
    );
    return [IgesPiece(SplineCurve(s), 0, 1)];
  }

  /// Straight lines through points.
  List<IgesPiece> _path(IgesEntity e, IgesPlace place) {
    if (!const [11, 12, 13, 63].contains(e.form)) return const [];
    final (first, each) = switch (e.whole(0)) {
      1 => (3, 2),
      2 => (2, 3),
      _ => (2, 6),
    };
    final z = e.number(2);
    final points = [
      for (var i = 0; i < e.count(1, first, each); i++)
        place.point(
          each == 2
              ? CadVec3(e.number(first + 2 * i), e.number(first + 2 * i + 1), z)
              : _triple(e, first + each * i),
        ),
    ];
    return [
      for (var i = 1; i < points.length; i++) ?line(points[i - 1], points[i]),
    ];
  }

  /// The Bezier poles of a cubic by its powers over a length of [h].
  static List<CadVec3> _powers(
    CadVec3 a,
    CadVec3 b,
    CadVec3 c,
    CadVec3 d,
    double h,
  ) {
    final u = b * (h / 3), v = c * (h * h / 3);
    return [a, a + u, a + u * 2 + v, a + u * 3 + v * 3 + d * (h * h * h)];
  }

  static List<double> _tripled(List<double> t) => [
    t.first,
    for (final v in t) ...[v, v, v],
    t.last,
  ];

  static bool _grow(List<double> t) {
    for (var i = 1; i < t.length; i++) {
      if (!(t[i] > t[i - 1])) return false;
    }
    return t.length > 1;
  }

  List<IgesPiece> _cubics(IgesEntity e, IgesPlace place) {
    // Each has 13 numbers: where it starts, and four for each direction.
    final n = e.count(3, 5, 13);
    final t = [for (var i = 0; i <= n; i++) e.number(4 + i)];
    if (!_grow(t)) return const [];
    final poles = <CadVec3>[];
    for (var i = 0; i < n; i++) {
      final at = 5 + n + 12 * i;
      CadVec3 power(int k) =>
          CadVec3(e.number(at + k), e.number(at + 4 + k), e.number(at + 8 + k));
      final own = _powers(
        power(0),
        power(1),
        power(2),
        power(3),
        t[i + 1] - t[i],
      );
      poles.addAll(i == 0 ? own : own.skip(1));
    }
    return [
      IgesPiece(
        SplineCurve(
          BSpline(3, _tripled(t), [for (final p in poles) place.point(p)]),
        ),
        t.first,
        t.last,
      ),
    ];
  }

  List<IgesPiece> _spline(IgesEntity e, IgesPlace place) {
    final k = e.whole(0), m = e.whole(1);
    // Knots, weights and points, after two counts and four yes or no.
    if (m < 1 || m > 25 || k < m) return const [];
    if (6 + k + m + 2 + 4 * (k + 1) > e.values.length) return const [];
    final weights = 6 + k + m + 2, points = weights + k + 1;
    final s = BSpline.fromEntity(
      CadSpline(
        const CadEntityProps(),
        degree: m,
        knots: [for (var i = 0; i < k + m + 2; i++) e.number(6 + i)],
        weights: [for (var i = 0; i <= k; i++) e.number(weights + i, 1)],
        controlPoints: [
          for (var i = 0; i <= k; i++) place.point(_triple(e, points + 3 * i)),
        ],
      ),
    );
    if (s == null) return const [];
    final end = points + 3 * (k + 1);
    var from = e.number(end, s.from), to = e.number(end + 1, s.to);
    from = math.max(from, s.from);
    to = math.min(to, s.to);
    if (!(from < to)) (from, to) = (s.from, s.to);
    return [IgesPiece(SplineCurve(s), from, to)];
  }

  // Surfaces.

  /// The surface [e]. Null when it can't be read.
  IgesSurface? surface(IgesEntity e, IgesPlace outer, [int depth = 0]) {
    final place = placeOf(e, outer);
    switch (e.type) {
      case 108:
        final n = _triple(e, 0);
        if (n.length == 0) return null;
        final at = n * (e.number(3) / n.dot(n));
        final bounds = file.one(e[4]);
        return IgesSurface(
          StepPlane(frameAt(place.point(at), place.vector(n))),
          edge: bounds.type == 0 ? null : curve(bounds, place),
        );
      case 114:
        return _patches(e, place);
      case 118:
        return _ruled(e, place);
      case 120:
        return _turned(e, place);
      case 122:
        final base = _single(curve(file.one(e[0]), place));
        if (base == null) return null;
        final along = place.point(_triple(e, 1)) - base.start;
        if (along.length < 1e-9) return null;
        // The file goes along it as it is drawn.
        final c = base.curve;
        final moved = IgesPiece(
          c.moved(Frame3(along, Frame3.world.x, Frame3.world.y, CadVec3.unitZ)),
          base.from,
          base.to,
        );
        final whole = base.to - base.from;
        return IgesSurface(
          StepExtrusion(c, along),
          edge: _round(IgesPiece(c, base.from, base.to), moved),
          onto: (u, v) => c.at(base.from + u * whole) + along * v,
        );
      case 128:
        return _splineSurface(e, place);
      case 140 when depth < 5:
        final base = surface(file.one(e[4]), place, depth + 1);
        if (base == null) return null;
        // Out on the side that this points to.
        final side = place.vector(_triple(e, 0));
        final s = base.surface;
        final (u, v) = s.foot(base.edge?.firstOrNull?.start ?? CadVec3.zero);
        final n = s.normal(u, v, 1e-4, 1e-4);
        final away = e.number(3) * place.scale * (n.dot(side) < 0 ? -1 : 1);
        return IgesSurface(StepOffset(s, away), flipped: base.flipped);
    }
    // The others are by a point, directions and sizes.
    final at = file.one(e[0]);
    if (at.type != 116) return null;
    final o = pointOf(at, place);
    Frame3? frame(int axis, int side) {
      final z = _direction(file.one(e[axis]), place);
      return z == null
          ? null
          : frameAt(o, z, _direction(file.one(e[side]), place));
    }

    double size(int i) => e.number(i) * place.scale;
    switch (e.type) {
      case 190:
        final f = frame(1, 2);
        if (f == null) return null;
        return IgesSurface(
          StepPlane(f),
          onto: (u, v) => f.at(u * place.scale, v * place.scale),
        );
      case 192:
        final f = frame(1, 3);
        return f == null || !(size(2) > 0)
            ? null
            : IgesSurface(StepCone(f, size(2)));
      case 194:
        final f = frame(1, 4);
        final slope = math.tan(e.number(3) * math.pi / 180);
        return f == null || !(size(2) >= 0)
            ? null
            : IgesSurface(StepCone(f, size(2), slope));
      case 196:
        final f = frame(2, 3) ?? frameAt(o, CadVec3.unitZ);
        return size(1) > 0 ? IgesSurface(StepSphere(f, size(1))) : null;
      case 198:
        final f = frame(1, 4);
        return f == null || !(size(3) > 0)
            ? null
            : IgesSurface(StepTorus(f, size(2), size(3)));
    }
    return null;
  }

  /// The outline between two curves that run the same way.
  static List<IgesPiece> _round(IgesPiece a, IgesPiece b) => [
    a,
    ?line(a.end, b.end),
    b.opposite,
    ?line(b.start, a.start),
  ];

  /// [chain] as one curve, which it is by itself when it has one piece.
  IgesPiece? _single(List<IgesPiece> chain) {
    if (chain.length == 1) return chain.single;
    final s = _joined(chain);
    return s == null ? null : IgesPiece(SplineCurve(s), 0, 1);
  }

  /// [chain], as [curve] gives it, as one spline from 0 to 1.
  BSpline? _joined(List<IgesPiece> chain) {
    final parts = [
      for (final p in chain)
        for (final s in switch (p.curve) {
          LineCurve() => [
            BSpline(1, const [0, 0, 1, 1], [p.start, p.end]),
          ],
          final EllipseCurve c => c.arcs(p.from, p.to),
          SplineCurve(:final spline) => [spline.part(p.from, p.to)],
          CrossingCurve() => const <BSpline>[],
        })
          s,
    ];
    if (parts.isEmpty) return null;
    if (parts.length == 1) return _paced(parts.single, 0, 1);
    final degree = parts.fold(1, (d, s) => math.max(d, s.degree));
    final knots = [for (var i = 0; i <= degree; i++) 0.0];
    final poles = <CadVec3>[], weights = <double>[];
    for (final (i, s) in parts.indexed) {
      final from = i / parts.length, to = (i + 1) / parts.length;
      for (final (_, end, bent) in _spans(_paced(s, from, to))) {
        final b = _raised(bent, degree);
        final last = weights.isEmpty ? 1.0 : weights.last;
        // The weights go on from those before, which changes nothing.
        final k = last / b.weights!.first;
        poles.addAll(poles.isEmpty ? b.poles : b.poles.skip(1));
        weights.addAll([
          for (final w in b.weights!.skip(weights.isEmpty ? 0 : 1)) w * k,
        ]);
        knots.addAll([for (var j = 0; j < degree; j++) end]);
      }
    }
    return BSpline(degree, knots..add(1), poles, weights);
  }

  /// [s] with its knots from [from] to [to].
  static BSpline _paced(BSpline s, double from, double to) => BSpline(
    s.degree,
    [
      for (final k in s.knots)
        k == s.to ? to : from + (to - from) * (k - s.from) / (s.to - s.from),
    ],
    s.poles,
    s.weights,
  );

  /// The stretches of [s] between its knots, each without any.
  static List<(double, double, BSpline)> _spans(BSpline s) => [
    for (var i = 1; i < s.stops.length; i++)
      (s.stops[i - 1], s.stops[i], s.part(s.stops[i - 1], s.stops[i])),
  ];

  /// [s], which has no knots within, as one of a higher [degree], with
  /// weights.
  static BSpline _raised(BSpline s, int degree) {
    var w = s.weights ?? [for (final _ in s.poles) 1.0];
    var p = [for (final (i, q) in s.poles.indexed) q * w[i]];
    for (var d = s.degree; d < degree; d++) {
      double up(int i) => i / (d + 1);
      p = [
        for (var i = 0; i <= d + 1; i++)
          (i == 0 ? CadVec3.zero : p[i - 1] * up(i)) +
              (i > d ? CadVec3.zero : p[i] * (1 - up(i))),
      ];
      w = [
        for (var i = 0; i <= d + 1; i++)
          (i == 0 ? 0 : w[i - 1] * up(i)) + (i > d ? 0 : w[i] * (1 - up(i))),
      ];
    }
    return BSpline(
      degree,
      [
        for (var i = 0; i <= degree; i++) s.from,
        for (var i = 0; i <= degree; i++) s.to,
      ],
      [for (final (i, q) in p.indexed) q * (1 / w[i])],
      w,
    );
  }

  /// Straight lines between two curves.
  IgesSurface? _ruled(IgesEntity e, IgesPlace place) {
    final low = _joined(curve(file.one(e[0]), place));
    var high = _joined(curve(file.one(e[1]), place));
    if (low == null || high == null) return null;
    if (e.whole(2) == 1) high = _paced(high.reversed, 0, 1);
    // Both with the same knots, so that they make a grid.
    final stops = <double>[];
    for (final t in [...low.stops, ...high.stops]..sort()) {
      if (stops.isEmpty || t - stops.last > 1e-9) stops.add(t);
    }
    stops.last = 1;
    final degree = math.max(low.degree, high.degree);
    final knots = [for (var i = 0; i <= degree; i++) 0.0];
    final poles = <List<CadVec3>>[], weights = <List<double>>[];
    for (var i = 1; i < stops.length; i++) {
      final a = _raised(low.part(stops[i - 1], stops[i]), degree);
      final b = _raised(high.part(stops[i - 1], stops[i]), degree);
      for (var j = i == 1 ? 0 : 1; j <= degree; j++) {
        poles.add([a.poles[j], b.poles[j]]);
        weights.add([a.weights![j], b.weights![j]]);
      }
      knots.addAll([for (var j = 0; j < degree; j++) stops[i]]);
    }
    return _ofSpline(
      SplineSurface(
        degree,
        knots..add(1),
        1,
        const [0, 0, 1, 1],
        poles,
        weights,
      ),
    );
  }

  static IgesSurface _ofSpline(SplineSurface s) {
    IgesPiece side(int d, List<double> k, List<CadVec3> p, List<double>? w) =>
        IgesPiece(SplineCurve(BSpline(d, k, p, w)), k.first, k.last);
    final w = s.weights;
    final low = side(s.degreeU, s.knotsU, [
      for (final r in s.poles) r.first,
    ], w == null ? null : [for (final r in w) r.first]);
    final high = side(s.degreeU, s.knotsU, [
      for (final r in s.poles) r.last,
    ], w == null ? null : [for (final r in w) r.last]);
    final left = side(s.degreeV, s.knotsV, s.poles.first, w?.first);
    final right = side(s.degreeV, s.knotsV, s.poles.last, w?.last);
    return IgesSurface(
      StepSpline(s),
      edge: [
        for (final p in [low, right, high.opposite, left.opposite])
          if (!p.isPoint) p,
      ],
      onto: (u, v) => s
          .at(
            u.clamp(s.fromU, s.toU).toDouble(),
            v.clamp(s.fromV, s.toV).toDouble(),
          )
          .p,
    );
  }

  /// A curve turned about a line.
  IgesSurface? _turned(IgesEntity e, IgesPlace place) {
    final axis = _single(curve(file.one(e[0]), place));
    final base = _single(curve(file.one(e[1]), place));
    if (axis == null || base == null) return null;
    final along = axis.end - axis.start;
    if (along.length < 1e-12) return null;
    // Turning the way that a mirrored one does.
    final f = frameAt(axis.start, along * (place.isMirrored ? -1 : 1));
    final from = e.number(2);
    var to = e.number(3, 2 * math.pi);
    if (to <= from) to += 2 * math.pi;
    final c = base.curve;
    final s = StepRevolution(f, c, range: (base.from, base.to));
    IgesPiece at(double angle) => IgesPiece(
      c.moved(
        Frame3(
          f.origin,
          f.x * math.cos(angle) + f.y * math.sin(angle),
          f.y * math.cos(angle) - f.x * math.sin(angle),
          f.z,
        ).moveFrame(f.inverse),
      ),
      base.from,
      base.to,
    );
    IgesPiece ring(CadVec3 p) {
      final l = f.local(p), r = math.sqrt(l.x * l.x + l.y * l.y);
      final x = r < 1e-12 ? f.x : (f.x * l.x + f.y * l.y) * (1 / r);
      return IgesPiece(
        EllipseCurve.circle(f.at(0, 0, l.z), x, f.z.cross(x), r),
        from,
        to,
      );
    }

    // The file goes along the curve first, and its lines from 0 to 1.
    final whole = base.to - base.from;
    return IgesSurface(
      s,
      flipped: !place.isMirrored,
      edge: [
        for (final p in [
          ring(base.start),
          at(to),
          ring(base.end).opposite,
          at(from).opposite,
        ])
          if (!p.isPoint) p,
      ],
      onto: (t, angle) =>
          s.at(angle, c is LineCurve ? base.from + t * whole : t),
    );
  }

  IgesSurface? _splineSurface(IgesEntity e, IgesPlace place) {
    final n = e.whole(0) + 1, m = e.whole(1) + 1;
    final p = e.whole(2), q = e.whole(3);
    if (p < 1 || q < 1 || p > 25 || q > 25 || n <= p || m <= q) return null;
    final ku = 9, kv = ku + n + p + 1, weights = kv + m + q + 1;
    if (n > e.values.length || m > e.values.length) return null;
    final points = weights + n * m, end = points + 3 * n * m;
    if (end > e.values.length) return null;
    List<double> knots(int from, int count) => [
      for (var i = 0; i < count; i++) e.number(from + i),
    ];
    final u = knots(ku, n + p + 1), v = knots(kv, m + q + 1);
    for (final k in [u, v]) {
      for (var i = 1; i < k.length; i++) {
        if (!(k[i] >= k[i - 1])) return null;
      }
    }
    final w = [
      for (var i = 0; i < n; i++)
        [for (var j = 0; j < m; j++) e.number(weights + j * n + i, 1)],
    ];
    if (w.any((r) => r.any((x) => !(x > 0)))) return null;
    final first = w.first.first;
    final even = w.every((r) => r.every((x) => x == first));
    final s = StepSpline.clamped(p, u, q, v, [
      for (var i = 0; i < n; i++)
        [
          for (var j = 0; j < m; j++)
            place.point(_triple(e, points + 3 * (j * n + i))),
        ],
    ], even ? null : w);
    if (s == null) return null;
    // Only part of it can count.
    final all = s.surface;
    double within(int i, double or, double low, double high) =>
        e.number(end + i, or).clamp(low, high).toDouble();
    final u0 = within(0, all.fromU, all.fromU, all.toU);
    final u1 = within(1, all.toU, all.fromU, all.toU);
    final v0 = within(2, all.fromV, all.fromV, all.toV);
    final v1 = within(3, all.toV, all.fromV, all.toV);
    final cut = StepSpline.clamped(
      p,
      all.knotsU,
      q,
      all.knotsV,
      all.poles,
      all.weights,
      (u0, u1, v0, v1),
    );
    final out = _ofSpline(cut?.surface ?? all);
    return IgesSurface(s, edge: out.edge, onto: _ofSpline(all).onto);
  }

  /// A grid of patches by powers of two parameters.
  IgesSurface? _patches(IgesEntity e, IgesPlace place) {
    final m = e.whole(2), n = e.whole(3);
    if (m < 1 || n < 1 || m > e.values.length || n > e.values.length) {
      return null;
    }
    final u = [for (var i = 0; i <= m; i++) e.number(4 + i)];
    final v = [for (var j = 0; j <= n; j++) e.number(5 + m + j)];
    // The file has a row and a column more, which say nothing new.
    final from = 6 + m + n;
    if (!_grow(u) || !_grow(v)) return null;
    if (from + 48 * ((m - 1) * (n + 1) + n) > e.values.length) return null;
    final grid = [
      for (var i = 0; i <= 3 * m; i++) List.filled(3 * n + 1, CadVec3.zero),
    ];
    for (var i = 0; i < m; i++) {
      for (var j = 0; j < n; j++) {
        final at = from + 48 * (i * (n + 1) + j);
        CadVec3 power(int s, int t) {
          final k = at + 4 * t + s;
          return CadVec3(e.number(k), e.number(k + 16), e.number(k + 32));
        }

        final rows = [
          for (var t = 0; t < 4; t++)
            _powers(
              power(0, t),
              power(1, t),
              power(2, t),
              power(3, t),
              u[i + 1] - u[i],
            ),
        ];
        for (var a = 0; a < 4; a++) {
          final column = _powers(
            rows[0][a],
            rows[1][a],
            rows[2][a],
            rows[3][a],
            v[j + 1] - v[j],
          );
          for (var b = 0; b < 4; b++) {
            grid[3 * i + a][3 * j + b] = place.point(column[b]);
          }
        }
      }
    }
    return _ofSpline(SplineSurface(3, _tripled(u), 3, _tripled(v), grid));
  }

  /// The curve on [s] whose parameters [chain] gives, as short lines.
  List<IgesPiece> onto(IgesSurface s, List<IgesPiece> chain) {
    final at = s.onto;
    if (at == null) return const [];
    return [
      for (final p in chain)
        () {
          CadVec3 point(double t) {
            final q = p.curve.at(t);
            return at(q.x, q.y);
          }

          final points = [point(p.from)];
          var size = 0.0;
          for (var i = 0; i <= 8; i++) {
            final q = point(p.from + (p.to - p.from) * i / 8);
            size = math.max(size, (q - points.first).length);
          }
          void split(double a, CadVec3 pa, double b, CadVec3 pb, int depth) {
            final m = (a + b) / 2, pm = point(m);
            final straight = (pm - (pa + pb) * 0.5).length <= 1e-4 * size;
            if (depth > 9 || depth > 2 && straight) {
              points.add(pb);
              return;
            }
            split(a, pa, m, pm, depth + 1);
            split(m, pm, b, pb, depth + 1);
          }

          split(p.from, points.first, p.to, point(p.to), 0);
          return IgesPiece(
            SplineCurve(
              BSpline(1, [
                0,
                for (var i = 0; i < points.length; i++) i.toDouble(),
                points.length - 1.0,
              ], points),
            ),
            0,
            points.length - 1.0,
            backwards: p.backwards,
          );
        }(),
    ];
  }
}
