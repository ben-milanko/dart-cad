import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// An ellipse round [center] with one axis ending at [axisEnd] and
/// [otherLength] from the centre to the end of the other axis, which may
/// be the longer one. Null when either is 0.
CadEllipse? ellipseFrom(
  CadEntityProps props,
  CadVec3 center,
  CadVec3 axisEnd,
  double otherLength,
) {
  final axis = CadVec3(axisEnd.x - center.x, axisEnd.y - center.y);
  final length = axis.length;
  if (length == 0 || otherLength <= 0) return null;
  // The major axis has to be the longer: turn a quarter when it isn't.
  final longer = otherLength > length;
  return CadEllipse(
    props,
    center: center,
    majorAxis: longer
        ? CadVec3(-axis.y, axis.x) * (otherLength / length)
        : axis,
    ratio: longer ? length / otherLength : otherLength / length,
  );
}

/// A regular polygon of [sides] round (cx, cy). (px, py) is a corner, or
/// the middle of a side when [circumscribed] (the polygon is then drawn
/// round the circle through that point, not inside it).
CadPolyline polygonAround(
  CadEntityProps props,
  int sides,
  double cx,
  double cy,
  double px,
  double py, {
  bool circumscribed = false,
}) {
  final half = math.pi / sides;
  final r = math.sqrt(math.pow(px - cx, 2) + math.pow(py - cy, 2));
  final radius = circumscribed ? r / math.cos(half) : r;
  final first = math.atan2(py - cy, px - cx) + (circumscribed ? half : 0);
  return CadPolyline(
    props,
    vertices: [
      for (var i = 0; i < sides; i++)
        CadPolylineVertex(
          cx + radius * math.cos(first + 2 * half * i),
          cy + radius * math.sin(first + 2 * half * i),
        ),
    ],
    closed: true,
  );
}

/// A regular polygon of [sides] with one side from (x0, y0) to (x1, y1),
/// on the left of that direction.
CadPolyline polygonOnEdge(
  CadEntityProps props,
  int sides,
  double x0,
  double y0,
  double x1,
  double y1,
) {
  final h = 0.5 / math.tan(math.pi / sides);
  final dx = x1 - x0, dy = y1 - y0;
  final cx = (x0 + x1) / 2 - dy * h, cy = (y0 + y1) / 2 + dx * h;
  return polygonAround(props, sides, cx, cy, x0, y0);
}

/// [text] as MTEXT content that reads exactly as typed: the characters
/// MTEXT uses for formatting are escaped and line breaks become `\P`.
String escapeMText(String text) => text
    .replaceAllMapped(RegExp(r'[\\{}]'), (m) => '\\${m[0]}')
    .replaceAll('\n', r'\P');

/// A ring between circles of [inner] and [outer] diameter round
/// [center], filled (AutoCAD's DONUT): a wide polyline of two half
/// circles. An [inner] of 0 makes a disc. Null when nothing is between
/// the circles.
CadPolyline? donut(
  CadEntityProps props,
  CadVec3 center,
  double inner,
  double outer,
) {
  if (inner < 0 || outer <= inner) return null;
  final r = (inner + outer) / 4, width = (outer - inner) / 2;
  return CadPolyline(
    props,
    vertices: [
      for (final x in [center.x - r, center.x + r])
        CadPolylineVertex(
          x,
          center.y,
          bulge: 1,
          startWidth: width,
          endWidth: width,
        ),
    ],
    constantWidth: width,
    elevation: center.z,
    closed: true,
  );
}

/// The smooth curve drawn towards [points] without passing through them: a
/// cubic B-spline that starts and ends at the first and last, or runs
/// smoothly round when [closed]. Fewer than four points make a lower
/// degree. Null with fewer than two, or three when closed.
CadSpline? splineByControlPoints(
  CadEntityProps props,
  List<CadVec3> points, {
  bool closed = false,
}) {
  final n = points.length;
  if (n < (closed ? 3 : 2)) return null;
  if (closed) {
    // The first three points again, on even knots, join the ends up.
    final ctrl = [...points, ...points.take(3)];
    return CadSpline(
      props,
      degree: 3,
      controlPoints: ctrl,
      knots: [for (var i = 0; i < ctrl.length + 4; i++) i.toDouble()],
      closed: true,
    );
  }
  final degree = math.min(3, n - 1);
  final spans = n - degree;
  return CadSpline(
    props,
    degree: degree,
    controlPoints: points,
    knots: [
      for (var i = 0; i < n + degree + 1; i++)
        (i - degree).clamp(0, spans).toDouble(),
    ],
  );
}
