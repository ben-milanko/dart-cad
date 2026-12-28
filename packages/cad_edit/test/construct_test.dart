import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: '0');
Matcher near(double v) => closeTo(v, 1e-9);

void main() {
  group('ellipseFrom', () {
    test('keeps the given axis when it is the longer', () {
      final e = ellipseFrom(p0, const CadVec3(1, 2), const CadVec3(5, 2), 1)!;
      expect(e.center, const CadVec3(1, 2));
      expect(e.majorAxis, const CadVec3(4, 0));
      expect(e.ratio, near(0.25));
    });

    test('turns the major axis when the other is longer', () {
      final e = ellipseFrom(p0, CadVec3.zero, const CadVec3(2, 0), 8)!;
      expect(e.majorAxis.x, near(0));
      expect(e.majorAxis.y, near(8));
      expect(e.ratio, near(0.25));
    });

    test('needs two axes', () {
      expect(ellipseFrom(p0, CadVec3.zero, CadVec3.zero, 1), isNull);
      expect(ellipseFrom(p0, CadVec3.zero, const CadVec3(1, 0), 0), isNull);
    });
  });

  group('polygons', () {
    test('inscribed: corners on the circle, one at the point', () {
      final p = polygonAround(p0, 6, 10, 10, 15, 10);
      expect(p.closed, isTrue);
      expect(p.vertices, hasLength(6));
      expect(p.vertices.first.x, near(15));
      for (final v in p.vertices) {
        expect(
          math.sqrt(math.pow(v.x - 10, 2) + math.pow(v.y - 10, 2)),
          near(5),
        );
      }
    });

    test('circumscribed: the point is the middle of a side', () {
      final p = polygonAround(p0, 4, 0, 0, 5, 0, circumscribed: true);
      expect(p.vertices[0].x, near(5));
      expect(p.vertices[0].y, near(5));
      expect(p.vertices[3].x, near(5));
      expect(p.vertices[3].y, near(-5));
    });

    test('on an edge, to its left', () {
      final p = polygonOnEdge(p0, 4, 1, 1, 4, 1);
      final want = [(1, 1), (4, 1), (4, 4), (1, 4)];
      for (var i = 0; i < 4; i++) {
        expect(p.vertices[i].x, near(want[i].$1.toDouble()));
        expect(p.vertices[i].y, near(want[i].$2.toDouble()));
      }
    });
  });

  group('donut', () {
    test('is a ring as wide as the gap between the circles', () {
      final d = donut(p0, const CadVec3(10, 5), 4, 10)!;
      expect(d.closed, isTrue);
      expect(d.constantWidth, 3);
      expect([for (final v in d.vertices) v.x], [6.5, 13.5]);
      expect([for (final v in d.vertices) v.y], [5, 5]);
      expect([for (final v in d.vertices) v.bulge], [1, 1]);
    });

    test('without a hole is a disc', () {
      final d = donut(p0, const CadVec3(0, 0), 0, 8)!;
      expect(d.constantWidth, 4);
      expect(d.vertices.first.x, -2);
    });

    test('needs room between the circles', () {
      expect(donut(p0, const CadVec3(0, 0), 5, 5), isNull);
      expect(donut(p0, const CadVec3(0, 0), -1, 5), isNull);
    });
  });

  group('splineByControlPoints', () {
    const pts = [
      CadVec3(0, 0),
      CadVec3(10, 20),
      CadVec3(30, 20),
      CadVec3(40, 0),
      CadVec3(60, 10),
    ];

    test('starts and ends at the first and last point', () {
      final s = splineByControlPoints(p0, pts)!;
      expect(s.degree, 3);
      expect(s.knots, [0, 0, 0, 0, 1, 2, 2, 2, 2]);
      final drawn = splinePoints(s);
      expect(drawn.first.x, near(0));
      expect(drawn.last.x, near(60));
      expect(drawn.last.y, near(10));
    });

    test('has a lower degree with few points', () {
      expect(splineByControlPoints(p0, pts.sublist(0, 1)), isNull);
      expect(splineByControlPoints(p0, pts.sublist(0, 2))!.degree, 1);
      expect(splineByControlPoints(p0, pts.sublist(0, 3))!.degree, 2);
    });

    test('closed, runs smoothly round', () {
      expect(
        splineByControlPoints(p0, pts.sublist(0, 2), closed: true),
        isNull,
      );
      final s = splineByControlPoints(p0, pts, closed: true)!;
      expect(s.closed, isTrue);
      final drawn = splinePoints(s);
      final a = drawn.first, b = drawn.last;
      expect(a.x, near(b.x));
      expect(a.y, near(b.y));
      // One sixth, two thirds, one sixth of the first three points.
      expect(a.x, near(70 / 6));
      expect(a.y, near(100 / 6));
    });
  });

  group('revisionCloud', () {
    CadPolyline box(bool turned) => CadPolyline(
      p0,
      vertices: [
        for (final (x, y)
            in turned
                ? const [(0.0, 0.0), (0.0, 5.0), (20.0, 5.0), (20.0, 0.0)]
                : const [(0.0, 0.0), (20.0, 0.0), (20.0, 5.0), (0.0, 5.0)])
          CadPolylineVertex(x, y),
      ],
      closed: true,
      elevation: 3,
    );

    test('is round on the outside, with its tips on the outline', () {
      for (final turned in [false, true]) {
        final c = revisionCloud(p0, box(turned), 5)!;
        expect(c.closed, isTrue);
        expect(c.elevation, 3);
        expect(c.vertices, hasLength(10));
        expect(c.vertices.every((v) => v.x % 5 < 1e-9), isTrue);
        final e = entityExtent(c);
        expect(e.$1, lessThan(-1));
        expect(e.$2, greaterThan(21));
      }
    });

    test('keeps corners however long the arcs are', () {
      final c = revisionCloud(p0, box(false), 100)!;
      expect(c.vertices, hasLength(4));
    });

    test('goes round a circle, and along an open line', () {
      const circle = CadCircle(p0, center: CadVec3(0, 0), radius: 10);
      expect(revisionCloud(p0, circle, 6.3)!.vertices, hasLength(10));
      expect(revisionCloud(p0, circle, 900)!.vertices, hasLength(4));
      const line = CadLine(p0, start: CadVec3(0, 0), end: CadVec3(10, 0));
      final c = revisionCloud(p0, line, 5)!;
      expect(c.closed, isFalse);
      expect([for (final v in c.vertices) v.x], [0, 5, 10]);
      final arcs = CadPolyline(
        p0,
        vertices: const [
          CadPolylineVertex(0, 0, bulge: 1),
          CadPolylineVertex(10, 0),
        ],
      );
      expect(revisionCloud(p0, arcs, 5)!.vertices, hasLength(4));
    });

    test('not without a length or in 3D', () {
      const point = CadPoint(p0, position: CadVec3(0, 0));
      expect(revisionCloud(p0, point, 5), isNull);
      expect(revisionCloud(p0, box(false), 0), isNull);
      const tilted = CadPolyline(
        p0,
        vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(9, 0, z: 4)],
        is3d: true,
      );
      expect(revisionCloud(p0, tilted, 5), isNull);
    });
  });

  test('escaped MTEXT reads as typed', () {
    const typed = 'C:\\Projects\\{A}\nsecond';
    expect(escapeMText(typed), r'C:\\Projects\\\{A\}\Psecond');
    expect(plainMText(escapeMText(typed)), typed);
  });
}

/// Smallest and largest x of the arcs of [p].
(double, double) entityExtent(CadPolyline p) {
  final xs = [
    for (final c in curvesOf(p))
      if (c is CadArcCurve)
        for (var i = 0; i <= 20; i++)
          c.cx + c.r * math.cos(c.start + c.sweep * i / 20),
  ];
  return (xs.reduce(math.min), xs.reduce(math.max));
}
