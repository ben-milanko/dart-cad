import 'dart:math' as math;

import 'entities.dart';
import 'geometry.dart';

/// Which point of an object a dimension is attached to.
enum CadLinkPoint {
  /// The ends of a line, an arc or a segment of a polyline.
  start,
  end,

  /// Halfway along it.
  middle,

  /// The centre of a circle, an arc, an ellipse or a curved segment.
  center,

  /// Where a point, a text or a block reference is.
  position,

  /// Anywhere along the object, where [CadDimensionLink.param] says.
  along,
}

/// Attaches a point of a dimension to [object], an entity of the same space
/// by identity, so that the dimension follows when that changes. With a
/// [viewport], the dimension is on a sheet and the object is in the model
/// that it shows.
class CadDimensionLink {
  const CadDimensionLink(
    this.object,
    this.at, {
    this.segment = 0,
    this.param = 0,
    this.viewport,
  });

  final CadEntity object;
  final CadLinkPoint at;

  /// What the dimension sees [object] through, from the same sheet.
  final CadViewport? viewport;

  /// This link through [viewport], or within one space when that is null.
  CadDimensionLink through(CadViewport? viewport) => CadDimensionLink(
    object,
    at,
    segment: segment,
    param: param,
    viewport: viewport,
  );

  /// Which segment of a polyline, from 0.
  final int segment;

  /// For [CadLinkPoint.along]: the angle on a circle or arc in its OCS,
  /// radians, or how much of a line or segment comes before the point.
  final double param;

  /// Where the point is now, in WCS, on the sheet when there is a
  /// [viewport]. Null when the object has none such.
  CadVec3? get point {
    final p = _pieces(object).elementAtOrNull(segment)?.point(at, param);
    return p == null ? null : viewport?.toSheet(p) ?? p;
  }

  /// This link on [next], which takes the place of [object]. Null when it
  /// has no point that corresponds. Not for one through a [viewport].
  CadDimensionLink? on(CadEntity next) {
    final same = switch ((object, next)) {
      (final CadPolyline a, final CadPolyline b) =>
        a.vertices.length == b.vertices.length && a.closed == b.closed,
      (final a, final b) => a.runtimeType == b.runtimeType,
    };
    if (same) {
      return CadDimensionLink(next, at, segment: segment, param: param);
    }
    final p = point;
    return p == null
        ? null
        : CadDimensionLink.find(next, p, along: at == CadLinkPoint.along);
  }

  /// The link to the point of [e] that is at [p], in WCS. Points that are
  /// just somewhere [along] a curve count only when asked for, except the
  /// quadrants of a circle. [within] is how far off it may be, if more than
  /// rounding. With [through], [p] is where the point shows on the sheet.
  static CadDimensionLink? find(
    CadEntity e,
    CadVec3 p, {
    bool along = false,
    double within = 0,
    CadViewport? through,
  }) {
    final near = math.max(within, tolerance(p));
    bool isAt(CadVec3? q) =>
        q != null &&
        (through == null
            ? (q - p).length <= near
            : (through.toSheet(q) - CadVec3(p.x, p.y)).length <= near);
    for (final (i, piece) in _pieces(e).indexed) {
      for (final at in CadLinkPoint.values) {
        if (at != CadLinkPoint.along && isAt(piece.point(at, 0))) {
          return CadDimensionLink(e, at, segment: i, viewport: through);
        }
      }
    }
    for (final (i, piece) in _pieces(e).indexed) {
      for (final t in [
        if (along) ?piece.paramOf(p, through),
        if (e is CadCircle)
          for (var k = -1; k < 3; k++) k * math.pi / 2,
      ]) {
        if (isAt(piece.point(CadLinkPoint.along, t))) {
          return CadDimensionLink(
            e,
            CadLinkPoint.along,
            segment: i,
            param: t,
            viewport: through,
          );
        }
      }
    }
    return null;
  }

  /// How far apart two points near [p] can be and still be the same one.
  static double tolerance(CadVec3 p) =>
      1e-7 * [1.0, p.x.abs(), p.y.abs(), p.z.abs()].reduce(math.max);

  static List<_Piece> _pieces(CadEntity e) => switch (e) {
    CadLine() => [_Straight(e.start, e.end)],
    CadCircle() => [_Round(e.center, e.radius, e.normal)],
    CadArc() => [
      _Round(
        e.center,
        e.radius,
        e.normal,
        start: e.startAngle,
        sweep: _turn(e.endAngle - e.startAngle),
      ),
    ],
    CadEllipse() => [_Spot(CadLinkPoint.center, e.center)],
    CadPoint() => [_Spot(CadLinkPoint.position, e.position)],
    CadText() => [_Spot(CadLinkPoint.position, ocsToWcs(e.normal, e.position))],
    CadMText() => [_Spot(CadLinkPoint.position, e.position)],
    CadInsert() => [
      _Spot(CadLinkPoint.position, ocsToWcs(e.normal, e.position)),
    ],
    CadPolyline() => [
      for (
        var i = 0;
        i < (e.closed ? e.vertices.length : e.vertices.length - 1);
        i++
      )
        _segment(e, e.vertices[i], e.vertices[(i + 1) % e.vertices.length]),
    ],
    _ => const [],
  };

  static _Piece _segment(
    CadPolyline e,
    CadPolylineVertex a,
    CadPolylineVertex b,
  ) {
    if (e.is3d) {
      return _Straight(CadVec3(a.x, a.y, a.z), CadVec3(b.x, b.y, b.z));
    }
    final from = CadVec3(a.x, a.y, e.elevation);
    final to = CadVec3(b.x, b.y, e.elevation);
    final k = a.bulge, d = to - from;
    if (k == 0 || d.length == 0) {
      return _Straight(ocsToWcs(e.normal, from), ocsToWcs(e.normal, to));
    }
    final up = (1 - k * k) / (4 * k);
    final center = (from + to) * 0.5 + CadVec3(-d.y, d.x) * up;
    return _Round(
      center,
      (from - center).length,
      e.normal,
      start: math.atan2(from.y - center.y, from.x - center.x),
      sweep: 4 * math.atan(k),
    );
  }

  /// [a] as a turn of more than nothing, up to a full one.
  static double _turn(double a) {
    final t = a % (2 * math.pi);
    return t == 0 ? 2 * math.pi : t;
  }
}

/// How a reader attaches a dimension to what the file says it follows.
extension CadDimensionLinks on CadDimension {
  /// This attached to [objects], or null when none has a point of it.
  ///
  /// Which point goes with which object shows from where they are. The
  /// numbers that files have for the parts of an object aren't documented.
  CadDimension? attachedTo(List<CadEntity> objects) {
    // The file says they belong together, and some programs round the points.
    final size = [for (final p in points) (p - points.first).length]
        .fold(0.0, math.max);
    CadDimensionLink? link(CadVec3 p, {required bool along}) => objects
        .map(
          (e) => CadDimensionLink.find(e, p, along: along, within: size * 1e-4),
        )
        .nonNulls
        .firstOrNull;
    // Where the line goes is not measured.
    final measured =
        kind == CadDimensionKind.radius || kind == CadDimensionKind.diameter
        ? points.length
        : points.length - 1;
    final links = [
      for (final (i, p) in points.indexed)
        i < measured ? link(p, along: false) ?? link(p, along: true) : null,
    ];
    return links.every((l) => l == null) ? null : copyWith(links: links);
  }
}

sealed class _Piece {
  const _Piece();
  CadVec3? point(CadLinkPoint at, double param);

  /// The parameter of the place on this nearest to [p], or that shows
  /// nearest to it on the sheet of [view].
  double? paramOf(CadVec3 p, CadViewport? view) => null;
}

class _Spot extends _Piece {
  const _Spot(this.kind, this.at);
  final CadLinkPoint kind;
  final CadVec3 at;

  @override
  CadVec3? point(CadLinkPoint at, double param) => at == kind ? this.at : null;
}

class _Straight extends _Piece {
  const _Straight(this.a, this.b);
  final CadVec3 a, b;

  @override
  CadVec3? point(CadLinkPoint at, double param) => switch (at) {
    CadLinkPoint.start => a,
    CadLinkPoint.end => b,
    CadLinkPoint.middle => (a + b) * 0.5,
    CadLinkPoint.along => a + (b - a) * param,
    CadLinkPoint.center || CadLinkPoint.position => null,
  };

  @override
  double? paramOf(CadVec3 p, CadViewport? view) {
    final from = view?.toSheet(a) ?? a;
    final d = (view?.toSheet(b) ?? b) - from, l = d.dot(d);
    return l == 0 ? null : ((p - from).dot(d) / l).clamp(0.0, 1.0);
  }
}

class _Round extends _Piece {
  const _Round(
    this.center,
    this.radius,
    this.normal, {
    this.start = 0,
    this.sweep,
  });

  /// OCS.
  final CadVec3 center, normal;
  final double radius, start;

  /// Null for a full circle, which has no ends.
  final double? sweep;

  @override
  CadVec3? point(CadLinkPoint at, double param) {
    if (at == CadLinkPoint.center) return ocsToWcs(normal, center);
    final turn = sweep;
    if (turn == null && at != CadLinkPoint.along) return null;
    final angle = switch (at) {
      CadLinkPoint.start => start,
      CadLinkPoint.end => start + turn!,
      CadLinkPoint.middle => start + turn! / 2,
      CadLinkPoint.along => param,
      CadLinkPoint.center || CadLinkPoint.position => null,
    };
    if (angle == null) return null;
    return ocsToWcs(
      normal,
      center + CadVec3(math.cos(angle), math.sin(angle)) * radius,
    );
  }

  @override
  double? paramOf(CadVec3 p, CadViewport? view) {
    var at = p;
    if (view != null) {
      // Along the line of sight, to the plane this lies in.
      final (_, _, sight) = view.axes;
      final (_, _, n) = ocsAxes(normal);
      final q = view.toModel(p), slant = sight.dot(n);
      if (slant.abs() < 1e-9) return null;
      at = q + sight * ((ocsToWcs(normal, center) - q).dot(n) / slant);
    }
    final q = wcsToOcs(normal, at) - center;
    return math.atan2(q.y, q.x);
  }
}
