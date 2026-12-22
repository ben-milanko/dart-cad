import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: 'A');

Matcher near(num v, [double eps = 1e-7]) => closeTo(v, eps);

/// (x, y) or (x, y, bulge) per vertex.
CadPolyline poly(
  List<List<double>> v, {
  bool closed = false,
  double width = 0,
}) => CadPolyline(
  p0,
  vertices: [
    for (final p in v)
      CadPolylineVertex(p[0], p[1], bulge: p.length > 2 ? p[2] : 0),
  ],
  closed: closed,
  elevation: 3,
  constantWidth: width,
);

List<CadPolyline> offset(CadEntity e, double d, double x, double y) =>
    offsetEntity(e, d, x, y)!.cast<CadPolyline>();

void expectVertices(CadPolyline p, List<List<double>> v) {
  final got = [
    for (final a in p.vertices) [a.x, a.y, a.bulge],
  ];
  expect(got, hasLength(v.length), reason: '$got');
  for (var i = 0; i < v.length; i++) {
    expect(got[i][0], near(v[i][0]), reason: '$got');
    expect(got[i][1], near(v[i][1]), reason: '$got');
    expect(got[i][2], near(v[i].length > 2 ? v[i][2] : 0), reason: '$got');
  }
}

double distanceTo(CadPolyline e, double x, double y) {
  var best = double.infinity;
  for (final c in curvesOf(e)) {
    double to(double a, double b) =>
        math.sqrt(math.pow(a - x, 2) + math.pow(b - y, 2));
    switch (c) {
      case CadSegment(:final x0, :final y0, :final x1, :final y1):
        final dx = x1 - x0, dy = y1 - y0, l2 = dx * dx + dy * dy;
        if (l2 == 0) continue;
        final t = (((x - x0) * dx + (y - y0) * dy) / l2).clamp(0.0, 1.0);
        best = math.min(best, to(x0 + dx * t, y0 + dy * t));
      case CadArcCurve(:final cx, :final cy, :final r):
        if (c.contains(math.atan2(y - cy, x - cx))) {
          best = math.min(best, (to(cx, cy) - r).abs());
        }
        for (final a in [c.start, c.start + c.sweep]) {
          best = math.min(best, to(cx + r * math.cos(a), cy + r * math.sin(a)));
        }
    }
  }
  return best;
}

bool crosses(CadPolyline e) {
  final c = curvesOf(e);
  for (var i = 0; i < c.length; i++) {
    for (var j = 0; j < i; j++) {
      final apart = math.min(i - j, e.closed ? c.length - i + j : i);
      // Neighbours share a corner.
      if (intersect(c[i], c[j]).length > (apart == 1 ? 1 : 0)) return true;
    }
  }
  return false;
}

/// Points along each segment of [e], with the unit normal to the left.
Iterable<(double, double, double, double)> along(CadPolyline e) sync* {
  final curves = curvesOf(e);
  for (var i = 0; i < curves.length; i++) {
    for (var k = 1; k < 20; k++) {
      final t = k / 20;
      switch (curves[i]) {
        case CadSegment(:final x0, :final y0, :final x1, :final y1):
          final dx = x1 - x0, dy = y1 - y0, l = math.sqrt(dx * dx + dy * dy);
          if (l > 0) yield (x0 + dx * t, y0 + dy * t, -dy / l, dx / l);
        case CadArcCurve(:final cx, :final cy, :final r):
          final c = curves[i] as CadArcCurve;
          final a = c.start + c.sweep * t;
          final s = e.vertices[i].bulge > 0 ? -1.0 : 1.0;
          final nx = math.cos(a), ny = math.sin(a);
          yield (cx + r * nx, cy + r * ny, nx * s, ny * s);
      }
    }
  }
}

void main() {
  group('offsetEntity', () {
    test('lines, circles and arcs', () {
      const line = CadLine(p0, start: CadVec3(0, 0), end: CadVec3(10, 0));
      final l = offsetEntity(line, 2, 5, -1)!.single as CadLine;
      expect((l.start.y, l.end.y), (-2, -2));
      expect(
        offsetEntity(
          const CadLine(p0, start: CadVec3.zero, end: CadVec3.zero),
          1,
          0,
          0,
        ),
        isNull,
      );
      const circle = CadCircle(p0, center: CadVec3.zero, radius: 5);
      expect((offsetEntity(circle, 2, 9, 0)!.single as CadCircle).radius, 7);
      expect((offsetEntity(circle, 2, 1, 0)!.single as CadCircle).radius, 3);
      expect(offsetEntity(circle, 5, 1, 0), isEmpty);
      const arc = CadArc(
        p0,
        center: CadVec3.zero,
        radius: 5,
        startAngle: 1,
        endAngle: 2,
      );
      final a = offsetEntity(arc, 2, 9, 0)!.single as CadArc;
      expect((a.radius, a.startAngle, a.endAngle), (7, 1, 2));
      expect(offsetEntity(arc, 6, 1, 0), isEmpty);
    });

    test('what it does not work on', () {
      expect(
        offsetEntity(const CadPoint(p0, position: CadVec3.zero), 1, 0, 0),
        isNull,
      );
      expect(
        offsetEntity(
          poly([
            [1, 1],
            [1, 1],
          ]),
          1,
          0,
          0,
        ),
        isNull,
      );
      expect(
        offsetEntity(
          const CadPolyline(
            p0,
            vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(1, 0)],
            is3d: true,
          ),
          1,
          0,
          5,
        ),
        isNull,
      );
    });

    final square = poly(
      [
        [0, 0],
        [10, 0],
        [10, 10],
        [0, 10],
      ],
      closed: true,
      width: 0.5,
    );

    test('a square both ways keeps its properties', () {
      final inside = offset(square, 1, 5, 4).single;
      expectVertices(inside, [
        [1, 1],
        [9, 1],
        [9, 9],
        [1, 9],
      ]);
      expect(inside.closed, isTrue);
      expect(inside.props, same(p0));
      expect((inside.elevation, inside.constantWidth), (3, 0.5));
      // The side is judged at the corner too.
      for (final (x, y) in [(5.0, -3.0), (-2.0, -1.0), (12.0, 11.0)]) {
        expectVertices(offset(square, 1, x, y).single, [
          [-1, -1],
          [11, -1],
          [11, 11],
          [-1, 11],
        ]);
      }
    });

    test('nothing is left of a square past its middle', () {
      for (final d in [5.0, 8.0, 20.0, 50.0, 1000.0]) {
        expect(offsetEntity(square, d, 5, 4), isEmpty, reason: '$d');
      }
      expect(offset(square, 4.99, 5, 4), hasLength(1));
      expect(
        offsetEntity(
          poly([
            [0, 0],
            [20, 0],
            [20, 10],
            [0, 10],
          ], closed: true),
          5,
          9,
          4,
        ),
        isEmpty,
      );
    });

    test('a shape with a narrow waist comes apart', () {
      final waist = poly([
        [0, 0],
        [10, 0],
        [10, 4],
        [20, 4],
        [20, 0],
        [30, 0],
        [30, 10],
        [20, 10],
        [20, 6],
        [10, 6],
        [10, 10],
        [0, 10],
      ], closed: true);
      final parts = offset(waist, 2, 5, 5);
      expect(parts, hasLength(2));
      expectVertices(parts[0], [
        [2, 2],
        [8, 2],
        [8, 8],
        [2, 8],
      ]);
      expect(parts[1].closed, isTrue);
      expect(offset(waist, 0.5, 5, 5).single.vertices, hasLength(12));
      // The corners reach each other in a straight line.
      expectVertices(offset(waist, 1.5, 5, 5).first, [
        [1.5, 1.5],
        [8.5, 1.5],
        [8.5, 8.5],
        [1.5, 8.5],
      ]);
      // Round corners where straight ones would leave a gap.
      final skew = poly([
        [0, 0],
        [10, 0],
        [9, 4],
        [20, 4],
        [20, 0],
        [30, 0],
        [30, 10],
        [20, 10],
        [20, 6],
        [10, 6],
        [10, 10],
        [0, 10],
      ], closed: true);
      final [left, right] = offset(skew, 1.5, 5, 5);
      expect(left.vertices.where((v) => v.bulge != 0), isNotEmpty);
      expectVertices(right, [
        [21.5, 1.5],
        [28.5, 1.5],
        [28.5, 8.5],
        [21.5, 8.5],
      ]);
    });

    test('arcs in a rounded rectangle', () {
      final q = math.tan(math.pi / 8);
      final slab = poly([
        [2, 0],
        [18, 0, q],
        [20, 2],
        [20, 8, q],
        [18, 10],
        [2, 10, q],
        [0, 8],
        [0, 2, q],
      ], closed: true);
      expectVertices(offset(slab, 1, 10, -5).single, [
        [2, -1],
        [18, -1, q],
        [21, 2],
        [21, 8, q],
        [18, 11],
        [2, 11, q],
        [-1, 8],
        [-1, 2, q],
      ]);
      expectVertices(offset(slab, 1, 10, 5).single, [
        [2, 1],
        [18, 1, q],
        [19, 2],
        [19, 8, q],
        [18, 9],
        [2, 9, q],
        [1, 8],
        [1, 2, q],
      ]);
      // The corners are used up, and the sides meet square.
      expectVertices(offset(slab, 3, 10, 5).single, [
        [3, 3],
        [17, 3],
        [17, 7],
        [3, 7],
      ]);
      expect(offsetEntity(slab, 6, 10, 5), isEmpty);
    });

    test('an open polyline ending in an arc', () {
      final hook = poly([
        [0, 0],
        [10, 0, 1],
        [10, 10],
      ]);
      expectVertices(offset(hook, 1, 5, 5).single, [
        [0, 1],
        [10, 1, 1],
        [10, 9],
      ]);
      expectVertices(offset(hook, 1, 5, -5).single, [
        [0, -1],
        [10, -1, 1],
        [10, 11],
      ]);
      // Nothing of the arc fits, and the line is only 5 from its end.
      final far = offset(hook, 6, 5, 3);
      expect(far.single.vertices, hasLength(2));
      expect(far.single.vertices.last.x, lessThan(10));
      // Clockwise.
      final down = poly([
        [0, 0],
        [10, 0, -1],
        [10, -10],
      ]);
      expectVertices(offset(down, 1, 25, -5).single, [
        [0, 1],
        [10, 1, -1],
        [10, -11],
      ]);
    });

    test('gaps at outside corners', () {
      // A line and an arc that meet again when extended.
      final dome = poly([
        [0, 0],
        [10, 0, 0.3],
        [0, 0],
      ], closed: true);
      final out = offset(dome, 1, 5, -4).single;
      expect(out.closed, isTrue);
      expect(out.vertices, hasLength(2));
      expect(out.vertices[0].y, near(-1));
      expect(out.vertices[0].x, lessThan(0));
      // Two arcs too far round to: an arc round the corner.
      final heart = poly([
        [0, 0, 1],
        [2, 0],
        [20, 0, 1],
        [22, 0],
      ]);
      expect(offset(heart, 5, 10, -3), isNotEmpty);
      final cusp = poly([
        [0, 0],
        [10, 0],
        [0, 0.01],
      ]);
      final tip = offset(cusp, 1, 5, -2).single;
      expect(tip.vertices, hasLength(4));
      expect(tip.vertices[1].bulge, near(1, 0.01));
    });

    test('a polyline that doubles back goes round the tip', () {
      final spike = poly([
        [0, 0],
        [10, 0],
        [0, 0],
      ]);
      expect(offset(spike, 1, 5, 1), hasLength(1));
      // Line out, arc back: they bend apart, so one side is the inside.
      final sliver = poly([
        [0, 0],
        [10, 0, -math.tan(0.05)],
        [0.0664, 0.9967],
      ]);
      expect(offset(sliver, 1, 5, -3).single.vertices, hasLength(4));
      expect(offset(sliver, 1, 5, 0.1), isEmpty);
    });

    test('one drawn back to its start is a ring', () {
      final ring = poly([
        [0, 0],
        [10, 0],
        [10, 10],
        [0, 10],
        [0, 0],
      ]);
      final out = offset(ring, 1, 5, -3).single;
      expect(out.closed, isFalse);
      expectVertices(out, [
        [-1, -1],
        [11, -1],
        [11, 11],
        [-1, 11],
        [-1, -1],
      ]);
      expect(offsetEntity(ring, 8, 5, 4), isEmpty);
    });

    test('a vertex along a straight stays', () {
      final p = poly([
        [0, 0],
        [5, 0],
        [10, 0],
      ]);
      expectVertices(offset(p, 1, 5, -5).single, [
        [0, -1],
        [5, -1],
        [10, -1],
      ]);
    });

    test('repeated vertices and survey coordinates', () {
      const x = 5.8e6, y = 3.2e5;
      final p = poly([
        [x, y],
        [x, y],
        [x + 10, y],
        [x + 10, y + 10],
      ]);
      expectVertices(offset(p, 1, x + 5, y + 5).single, [
        [x, y + 1],
        [x + 9, y + 1],
        [x + 9, y + 10],
      ]);
    });

    test('a long polyline is quick', () {
      final long = poly([
        for (var i = 0; i < 20000; i++)
          [i * 1.0, 3 * math.sin(i / 7), i.isEven ? 0.1 : -0.1],
      ]);
      final watch = Stopwatch()..start();
      expect(offset(long, 0.5, 100, 50), isNotEmpty);
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('random shapes: never too close, and nothing missing', () {
      final r = math.Random(7);
      for (var n = 0; n < 300; n++) {
        final closed = n.isEven;
        final count = 4 + r.nextInt(8);
        final shape = poly([
          for (var i = 0; i < count; i++)
            () {
              final a = 2 * math.pi * i / count, l = 4 + 8 * r.nextDouble();
              final bulge = r.nextBool() ? 0.0 : r.nextDouble() * 0.8 - 0.4;
              return [l * math.cos(a), l * math.sin(a), bulge];
            }(),
        ], closed: closed);
        if (crosses(shape)) continue;
        final d = 0.2 + 3 * r.nextDouble();
        final (x, y, nx, ny) = along(shape).elementAt(r.nextInt(19));
        for (final s in [1.0, -1.0]) {
          final reason = 'shape $n, side $s, distance $d';
          final out = offset(shape, d, x + nx * s * 1e-4, y + ny * s * 1e-4);
          for (final o in out) {
            for (final (ox, oy, _, _) in along(o)) {
              expect(
                distanceTo(shape, ox, oy),
                greaterThan(d - 1e-5),
                reason: reason,
              );
            }
          }
          for (final (px, py, mx, my) in along(shape)) {
            final qx = px + mx * s * d, qy = py + my * s * d;
            if (distanceTo(shape, qx, qy) < d - 1e-6) continue;
            final gap = out.fold(
              double.infinity,
              (best, o) => math.min(best, distanceTo(o, qx, qy)),
            );
            expect(gap, lessThan(1e-4), reason: '$reason at $px, $py');
          }
        }
      }
    });
  });
}
