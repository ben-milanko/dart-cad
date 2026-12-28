import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// A linear dimension measuring from [p1] to [p2] along [direction]
/// (radians; 0 for a horizontal dimension, π/2 vertical), or aligned with
/// the two points when that is null, with the dimension line through [at].
///
/// It has the sizes of [style], or with [textHeight] those of
/// [sizedDimStyle]. Null when there is nothing to measure.
CadDimension? newLinearDimension(
  CadEntityProps props, {
  required CadVec3 p1,
  required CadVec3 p2,
  required CadVec3 at,
  required double? direction,
  double? textHeight,
  CadDimStyle style = const CadDimStyle('Standard'),
}) => CadDimension(
  props,
  kind: direction == null ? CadDimensionKind.aligned : CadDimensionKind.linear,
  points: [p1, p2, at],
  angle: direction ?? 0,
  style: textHeight == null ? style : sizedDimStyle(style, textHeight),
).redrawn();

/// [style] with sizes that suit text of [textHeight], like those of
/// AutoCAD's ISO-25 style: arrows as long as the text is high, extension
/// lines a fifth of it off their origins and half of it past the line, and
/// up to two decimals.
CadDimStyle sizedDimStyle(CadDimStyle style, double textHeight) =>
    style.withValues({
      CadDimVar.scale: 1.0,
      CadDimVar.textHeight: textHeight,
      CadDimVar.arrowSize: textHeight,
      CadDimVar.extensionOffset: textHeight * 0.2,
      CadDimVar.extensionPast: textHeight * 0.5,
      CadDimVar.gap: textHeight * 0.25,
      CadDimVar.baselineSpacing: textHeight * 1.5,
      CadDimVar.textAbove: 1,
      CadDimVar.levelInside: 0,
      CadDimVar.levelOutside: 0,
      CadDimVar.lineInside: 1,
      CadDimVar.decimals: 2,
      CadDimVar.zeros: 8,
    });

/// The radius of the circle or arc of [radius] around [center], or its
/// diameter, with the text at [at]. Null when [at] gives no direction.
CadDimension? newRadialDimension(
  CadEntityProps props, {
  required CadVec3 center,
  required double radius,
  required CadVec3 at,
  required bool diameter,
  double? textHeight,
  CadDimStyle style = const CadDimStyle('Standard'),
}) {
  final way = at - center;
  if (way.length == 0) return null;
  final reach = way.normalized() * radius;
  return CadDimension(
    props,
    kind: diameter ? CadDimensionKind.diameter : CadDimensionKind.radius,
    points: [diameter ? center - reach : center, center + reach],
    textPosition: at,
    textMoved: true,
    style: textHeight == null ? style : sizedDimStyle(style, textHeight),
  ).redrawn();
}

/// The angle in the corner that holds [at], where its arc goes. [sides] is
/// the vertex and a point on each side, or the ends of two lines. Null when
/// those have no angle.
CadDimension? newAngularDimension(
  CadEntityProps props, {
  required List<CadVec3> sides,
  required CadVec3 at,
  double? textHeight,
  CadDimStyle style = const CadDimStyle('Standard'),
}) => CadDimension(
  props,
  kind: sides.length == 3
      ? CadDimensionKind.angularPoints
      : CadDimensionKind.angularLines,
  points: [...sides, at],
  style: textHeight == null ? style : sizedDimStyle(style, textHeight),
).redrawn();

/// How far [feature] is from [datum] along X or Y, with a leader to [end].
/// Without [alongX] a leader that goes up or down measures X, and one that
/// goes sideways Y.
CadDimension? newOrdinateDimension(
  CadEntityProps props, {
  required CadVec3 datum,
  required CadVec3 feature,
  required CadVec3 end,
  double? textHeight,
  bool? alongX,
  CadDimStyle style = const CadDimStyle('Standard'),
}) {
  final d = end - feature;
  return CadDimension(
    props,
    kind: CadDimensionKind.ordinate,
    points: [datum, feature, end],
    alongX: alongX ?? d.y.abs() >= d.x.abs(),
    style: textHeight == null ? style : sizedDimStyle(style, textHeight),
  ).redrawn();
}

/// Whether [nextDimension] works on [d].
bool canContinueDimension(CadDimension d) =>
    d.normal.isUnitZ &&
    d.measurement != null &&
    switch (d.kind) {
      CadDimensionKind.radius || CadDimensionKind.diameter => false,
      _ => true,
    };

/// Whether [p] is nearer the first than the second extension line of [d].
bool nearFirstExtension(CadDimension d, CadVec3 p) {
  if (d.corner case final c?) {
    final a = math.atan2(p.y - c.vertex.y, p.x - c.vertex.x);
    // How far round from the middle of the corner.
    final t = _signed(a - c.start - c.sweep / 2);
    return (t < 0) == _startsFirst(d, c);
  }
  if (d.kind == CadDimensionKind.ordinate) return false;
  final u = _along(d);
  double from(CadVec3 q) => (p - q).dot(u).abs();
  return from(d.points[0]) < from(d.points[1]);
}

/// The dimension to [to] that carries on from [d] in its style (AutoCAD's
/// DIMCONTINUE), or with [baseline] measures from where [d] does, a step
/// further out (DIMBASELINE). It starts at the second extension line of
/// [d], or for a baseline the first; [fromFirst] turns those round. An
/// ordinate one has the same datum, and lines up with [d].
CadDimension? nextDimension(
  CadDimension d,
  CadVec3 to, {
  required bool baseline,
  bool fromFirst = false,
  CadEntityProps? props,
}) {
  if (!canContinueDimension(d)) return null;
  CadDimension next(
    CadDimensionKind kind,
    List<CadVec3> points, {
    double angle = 0,
  }) => CadDimension(
    props ?? d.props,
    kind: kind,
    points: points,
    angle: angle,
    oblique: d.oblique,
    horizontal: d.horizontal,
    alongX: d.alongX,
    style: d.style,
    picture: d.picture, // for the height of the text
  );

  if (d.kind == CadDimensionKind.ordinate) {
    final x = CadVec3(math.cos(d.horizontal), math.sin(d.horizontal));
    final u = d.alongX ? CadVec3(-x.y, x.x) : x;
    final end = to + u * (d.points[2] - to).dot(u);
    return next(d.kind, [d.points[0], to, end]).redrawn();
  }
  final step = baseline
      ? d.style.number(CadDimVar.baselineSpacing) * d.style.scale
      : 0.0;
  if (d.corner case final c?) {
    final startFirst = _startsFirst(d, c) != fromFirst;
    // From the first side to the second, positive counter-clockwise.
    final way = startFirst ? 1 : -1;
    final atStart = startFirst == baseline;
    final from = atStart ? c.start : c.start + c.sweep;
    final origin = atStart ? c.origin1 : c.origin2;
    final v = to - c.vertex;
    if (v.x == 0 && v.y == 0) return null;
    var turn = way * (math.atan2(v.y, v.x) - from) % (2 * math.pi);
    // Not round the back to a point on the other side.
    if (!baseline && turn > math.pi) turn -= 2 * math.pi;
    CadVec3 on(double a, double r) =>
        c.vertex + CadVec3(math.cos(a), math.sin(a)) * r;
    return next(CadDimensionKind.angularPoints, [
      c.vertex,
      (origin - c.vertex).length == 0 ? on(from, c.radius) : origin,
      to,
      on(from + way * turn / 2, c.radius + step),
    ]).redrawn();
  }

  final u = _along(d), n = CadVec3(-u.y, u.x);
  final from = d.points[baseline == fromFirst ? 1 : 0];
  final out = (d.points[2] - d.points[0]).dot(n) < 0 ? -step : step;
  return next(CadDimensionKind.linear, [
    from,
    to,
    d.points[2] + n * out,
  ], angle: math.atan2(u.y, u.x)).redrawn();
}

/// The direction a linear or aligned dimension measures in.
CadVec3 _along(CadDimension d) => d.kind == CadDimensionKind.aligned
    ? (d.points[1] - d.points[0]).normalized()
    : CadVec3(math.cos(d.angle), math.sin(d.angle));

/// Whether [c] starts, counter-clockwise, at the side of [d] given first.
bool _startsFirst(CadDimension d, CadDimensionCorner c) {
  final p = d.points, lines = d.kind == CadDimensionKind.angularLines;
  final side = lines ? p[3] - p[2] : p[2] - p[0];
  final turn = _signed(math.atan2(side.y, side.x) - c.start).abs();
  // The corner can be on either side of where lines cross.
  return turn > 1e-9 && !(lines && turn > math.pi - 1e-9);
}

/// [a] between -pi and pi.
double _signed(double a) => math.atan2(math.sin(a), math.cos(a));

/// [d] drawn in [style]. Its text keeps the height it has unless [style]
/// says another: a layout's scale or the text style can have set it.
CadDimension restyleDimension(CadDimension d, CadDimStyle style) {
  double height(CadDimStyle s) =>
      s.textHeight * s.number(CadDimVar.scale); // 0 fits it to a layout
  final next = d.copyWith(
    style: style,
    picture: height(style) == height(d.style) ? null : const [],
  );
  // One that can't be drawn keeps the picture it came with.
  return next.redrawn() ?? d.copyWith(style: style);
}
