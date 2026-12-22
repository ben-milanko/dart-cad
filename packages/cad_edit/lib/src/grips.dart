import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';
import 'viewport.dart';

/// What dragging a grip does.
enum CadGripKind {
  /// Moves the whole entity.
  move,

  /// Moves one defining point (line end, polyline vertex, ...).
  stretch,

  /// Changes a radius (circle quadrant, arc midpoint), or turns the
  /// dimension of one.
  radius,

  /// Moves the text of a dimension.
  text,
}

/// A handle on a selected entity, in WCS.
class CadGrip {
  const CadGrip(this.x, this.y, this.kind, this.index);
  final double x, y;
  final CadGripKind kind;

  /// Which point of the entity, for [moveGrip].
  final int index;

  @override
  String toString() => 'CadGrip($x, $y, ${kind.name}, $index)';
}

CadVec3 _wcs(CadVec3 normal, CadVec3 p) =>
    normal.isUnitZ ? p : CadMatrix.ocs(normal).map(p);

CadVec3 _ocs(CadVec3 normal, CadVec3 p) {
  if (normal.isUnitZ) return p;
  final r = CadMatrix.ocs(normal);
  // Inverse of a rotation is its transpose.
  return CadVec3(
    r.a * p.x + r.d * p.y + r.g * p.z,
    r.b * p.x + r.e * p.y + r.h * p.z,
    r.c * p.x + r.f * p.y + r.i * p.z,
  );
}

CadGrip _g(CadVec3 p, CadGripKind k, int i) => CadGrip(p.x, p.y, k, i);

/// The grips AutoCAD shows for [e].
List<CadGrip> gripsOf(CadEntity e) {
  const s = CadGripKind.stretch, mv = CadGripKind.move;
  switch (e) {
    case CadLine(:final start, :final end):
      return [_g(start, s, 0), _g((start + end) * 0.5, mv, 1), _g(end, s, 2)];
    case CadPoint(:final position):
      return [_g(position, mv, 0)];
    case CadCircle(:final center, :final radius, :final normal):
      return [
        _g(_wcs(normal, center), mv, 0),
        for (var q = 0; q < 4; q++)
          _g(
            _wcs(
              normal,
              center +
                  CadVec3(
                    radius * math.cos(q * math.pi / 2),
                    radius * math.sin(q * math.pi / 2),
                  ),
            ),
            CadGripKind.radius,
            1 + q,
          ),
      ];
    case CadArc(
      :final center,
      :final radius,
      :final startAngle,
      :final endAngle,
      :final normal,
    ):
      var sweep = endAngle - startAngle;
      while (sweep <= 0) {
        sweep += 2 * math.pi;
      }
      CadVec3 at(double a) => _wcs(
        normal,
        center + CadVec3(radius * math.cos(a), radius * math.sin(a)),
      );
      return [
        _g(_wcs(normal, center), mv, 0),
        _g(at(startAngle), s, 1),
        _g(at(startAngle + sweep / 2), CadGripKind.radius, 2),
        _g(at(endAngle), s, 3),
      ];
    case CadEllipse(:final center, :final majorAxis):
      return [
        _g(center, mv, 0),
        _g(center + majorAxis, s, 1),
        _g(center - majorAxis, s, 2),
      ];
    case CadPolyline(:final vertices, :final elevation, :final normal):
      return [
        for (var i = 0; i < vertices.length; i++)
          _g(
            e.is3d
                ? CadVec3(vertices[i].x, vertices[i].y, vertices[i].z)
                : _wcs(
                    normal,
                    CadVec3(vertices[i].x, vertices[i].y, elevation),
                  ),
            s,
            i,
          ),
      ];
    case CadSolid(:final corners, :final normal):
      return [
        for (var i = 0; i < corners.length; i++)
          _g(_wcs(normal, corners[i]), s, i),
      ];
    case CadFace(:final corners):
      return [for (var i = 0; i < corners.length; i++) _g(corners[i], s, i)];
    case CadSpline(:final controlPoints, :final fitPoints):
      final pts = controlPoints.isNotEmpty ? controlPoints : fitPoints;
      return [for (var i = 0; i < pts.length; i++) _g(pts[i], s, i)];
    case CadText(:final position, :final normal):
      return [_g(_wcs(normal, position), mv, 0)];
    case CadMText(:final position):
      return [_g(position, mv, 0)];
    case CadInsert(:final block)
        when block.startsWith('*D') || block.startsWith('*d'):
      // The picture of a dimension sits at the origin; a grip there would
      // be far from anything on screen.
      return const [];
    case CadDimension(:final points, :final textPosition)
        when points.length == e.kind.pointCount:
      return [
        // STRETCH moves a circle as a whole or not at all, so also what
        // measures it.
        if (e.kind == CadDimensionKind.radius) ...[
          _g(points[0], mv, 0),
          _g(points[1], CadGripKind.radius, 1),
        ] else if (e.kind == CadDimensionKind.diameter) ...[
          _g((points[0] + points[1]) * 0.5, mv, 2),
          _g(points[0], CadGripKind.radius, 0),
          _g(points[1], CadGripKind.radius, 1),
        ] else
          for (var i = 0; i < points.length; i++) _g(points[i], s, i),
        if (textPosition != null && e.label != '')
          _g(textPosition, CadGripKind.text, points.length),
      ];
    case CadDimension():
      return const [];
    case CadInsert(:final position, :final normal):
      return [_g(_wcs(normal, position), mv, 0)];
    // Those of the shape it is cut to, so that its corners can be moved.
    // They come after the one in the middle.
    case CadViewport(:final center, :final boundary?):
      return [
        _g(center, mv, 0),
        for (final g in gripsOf(boundary))
          if (g.kind != CadGripKind.move)
            CadGrip(g.x, g.y, g.kind, g.index + 1),
      ];
    case CadViewport(:final center):
      final b = viewportBounds(e);
      return [
        _g(center, mv, 0),
        _g(CadVec3(b.minX, b.minY), s, 1),
        _g(CadVec3(b.maxX, b.minY), s, 2),
        _g(CadVec3(b.maxX, b.maxY), s, 3),
        _g(CadVec3(b.minX, b.maxY), s, 4),
      ];
    case CadHatch():
      return const [];
    case CadLeader(:final vertices):
      return [for (var i = 0; i < vertices.length; i++) _g(vertices[i], s, i)];
    case CadImage(:final position):
      return [_g(position, mv, 0)];
    case CadRay(:final start, :final direction):
      return [_g(start, mv, 0), _g(start + direction, s, 1)];
    case CadWipeout(:final boundary):
      return [for (var i = 0; i < boundary.length; i++) _g(boundary[i], s, i)];
    case CadMLine(:final vertices):
      // Moving one corner would mean working out the lines again.
      return [if (vertices.isNotEmpty) _g(vertices.first.point, mv, 0)];
    case CadTolerance(:final position):
      return [_g(position, mv, 0)];
  }
}

/// [e] with grip [g] dragged to (x, y).
CadEntity moveGrip(CadEntity e, CadGrip g, double x, double y) {
  if (g.kind == CadGripKind.move) {
    return transformEntity(e, CadMatrix.translation(x - g.x, y - g.y));
  }
  final p = e.props;
  switch (e) {
    case CadLine(:final start, :final end):
      return g.index == 0
          ? CadLine(p, start: CadVec3(x, y, start.z), end: end)
          : CadLine(p, start: start, end: CadVec3(x, y, end.z));
    case CadCircle(:final center, :final normal):
      final c = _wcs(normal, center);
      return CadCircle(
        p,
        center: center,
        radius: math.sqrt(math.pow(x - c.x, 2) + math.pow(y - c.y, 2)),
        normal: normal,
      );
    case CadArc(:final center, :final normal, :final radius):
      final q = _ocs(normal, CadVec3(x, y, _wcs(normal, center).z));
      final a = math.atan2(q.y - center.y, q.x - center.x);
      return CadArc(
        p,
        center: center,
        radius: g.kind == CadGripKind.radius
            ? math.sqrt(
                math.pow(q.x - center.x, 2) + math.pow(q.y - center.y, 2),
              )
            : radius,
        startAngle: g.index == 1 ? a : e.startAngle,
        endAngle: g.index == 3 ? a : e.endAngle,
        normal: normal,
      );
    case CadEllipse(:final center, :final majorAxis):
      final v = CadVec3(x - center.x, y - center.y, majorAxis.z);
      final major = g.index == 1 ? v : v * -1;
      return CadEllipse(
        p,
        center: center,
        majorAxis: major,
        ratio: majorAxis.length == 0
            ? e.ratio
            : (e.ratio * majorAxis.length / major.length).clamp(1e-6, 1.0),
        startParam: e.startParam,
        endParam: e.endParam,
        normal: e.normal,
      );
    case CadPolyline(:final vertices, :final normal, :final elevation):
      final v = vertices[g.index];
      final q = e.is3d
          ? CadVec3(x, y, v.z)
          : _ocs(
              normal,
              CadVec3(x, y, _wcs(normal, CadVec3(0, 0, elevation)).z),
            );
      final next = [...vertices];
      next[g.index] = CadPolylineVertex(
        q.x,
        q.y,
        z: v.z,
        bulge: v.bulge,
        startWidth: v.startWidth,
        endWidth: v.endWidth,
      );
      return CadPolyline(
        p,
        vertices: next,
        closed: e.closed,
        is3d: e.is3d,
        elevation: elevation,
        constantWidth: e.constantWidth,
        normal: normal,
      );
    case CadSolid(:final corners, :final normal):
      final next = [...corners];
      final c = corners[g.index];
      next[g.index] = _ocs(normal, CadVec3(x, y, _wcs(normal, c).z));
      return CadSolid(p, corners: next, normal: normal);
    case CadFace(:final corners):
      final next = [...corners];
      next[g.index] = CadVec3(x, y, corners[g.index].z);
      return CadFace(p, corners: next, hiddenEdges: e.hiddenEdges);
    case CadSpline():
      final fit = e.controlPoints.isEmpty;
      final pts = [...(fit ? e.fitPoints : e.controlPoints)];
      pts[g.index] = CadVec3(x, y, pts[g.index].z);
      return CadSpline(
        p,
        degree: e.degree,
        knots: e.knots,
        controlPoints: fit ? e.controlPoints : pts,
        weights: e.weights,
        // The curve no longer passes its fit points once a control point
        // has moved.
        fitPoints: fit ? pts : const [],
        startTangent: fit ? e.startTangent : null,
        endTangent: fit ? e.endTangent : null,
        spacing: e.spacing,
        closed: e.closed,
      );
    case CadLeader(:final vertices):
      final next = [...vertices];
      next[g.index] = CadVec3(x, y, vertices[g.index].z);
      return CadLeader(
        p,
        vertices: next,
        arrow: e.arrow,
        splined: e.splined,
        style: e.style,
        normal: e.normal,
        horizontal: e.horizontal,
        arrowSize: e.arrowSize,
        arrowBlock: e.arrowBlock,
      );
    case CadDimension():
      return _moveDimensionGrip(e, g, x, y);
    case CadRay(:final start, :final direction):
      final to = CadVec3(x - start.x, y - start.y, direction.z);
      return to.length == 0
          ? e
          : CadRay(
              p,
              start: start,
              direction: to.normalized(),
              bothWays: e.bothWays,
            );
    case CadWipeout(:final boundary):
      final next = [...boundary];
      next[g.index] = CadVec3(x, y, boundary[g.index].z);
      return CadWipeout(p, boundary: next, frame: e.frame);
    case CadViewport(:final boundary?):
      final next = moveGrip(
        boundary,
        CadGrip(g.x, g.y, g.kind, g.index - 1),
        x,
        y,
      );
      // Its last corners can be dragged on top of each other.
      return canCutViewport(next) ? cutViewport(e, next) : e;
    case CadViewport():
      final b = viewportBounds(e);
      final right = g.index == 2 || g.index == 3, top = g.index > 2;
      return resizeViewport(
        e,
        CadBounds()
          ..add(right ? b.minX : b.maxX, top ? b.minY : b.maxY)
          ..add(x, y),
      );
    default:
      return transformEntity(e, CadMatrix.translation(x - g.x, y - g.y));
  }
}

CadEntity _moveDimensionGrip(CadDimension e, CadGrip g, double x, double y) {
  CadVec3 to(CadVec3 from) => CadVec3(x, y, from.z);
  final p = [...e.points];
  final lined =
      e.kind == CadDimensionKind.linear || e.kind == CadDimensionKind.aligned;
  // Direction across the dimension line, for the plan view.
  CadVec3 across(List<CadVec3> p) {
    final a = e.kind == CadDimensionKind.aligned
        ? math.atan2(p[1].y - p[0].y, p[1].x - p[0].x)
        : math.atan2(
            _wcs(e.normal, CadVec3(math.cos(e.angle), math.sin(e.angle))).y,
            _wcs(e.normal, CadVec3(math.cos(e.angle), math.sin(e.angle))).x,
          );
    return CadVec3(-math.sin(a), math.cos(a));
  }

  CadDimension next;
  if (g.kind == CadGripKind.text) {
    final at = to(e.textPosition!);
    // The line follows the text, unless the style lets it go on its own.
    if (lined && e.style.integer(CadDimVar.textMove) == 0) {
      final n = across(p);
      p[2] = p[2] + n * (at - e.textPosition!).dot(n);
    }
    next = e.copyWith(points: p, textPosition: at, textMoved: true);
  } else if (g.kind == CadGripKind.radius) {
    // Turns about the centre: the curve it measures stays as it is.
    final c = e.kind == CadDimensionKind.radius ? p[0] : (p[0] + p[1]) * 0.5;
    final way = to(c) - c;
    if (way.length == 0) return e;
    final v = way.normalized() * (p[g.index] - c).length;
    final turn =
        math.atan2(way.y, way.x) -
        math.atan2(p[g.index].y - c.y, p[g.index].x - c.x);
    p[g.index] = c + v;
    if (e.kind == CadDimensionKind.diameter) p[1 - g.index] = c - v;
    final text = e.textPosition;
    next = e.copyWith(
      points: p,
      textPosition: text == null
          ? null
          : CadTransforms.rotate(c.x, c.y, turn).map(text),
    );
  } else {
    final i = g.index;
    var text = e.textPosition;
    if (lined && i == 2) {
      if (e.textMoved && text != null) {
        final n = across(p);
        text = text + n * (to(p[2]) - p[2]).dot(n);
      }
      p[2] = to(p[2]);
    } else if (e.kind == CadDimensionKind.aligned) {
      // The line stays as far from the points as it was.
      final off = (p[2] - p[0]).dot(across(p));
      p[i] = to(p[i]);
      p[2] = p[1] + across(p) * off;
    } else {
      p[i] = to(p[i]);
    }
    next = e.copyWith(points: p, textPosition: text);
  }
  return next.redrawn() ?? e;
}
