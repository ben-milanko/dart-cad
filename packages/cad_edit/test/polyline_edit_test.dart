// The polyline changes behind PEDIT.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: '0');
Matcher near(double v) => closeTo(v, 1e-9);

CadPolyline poly(
  List<(double, double, double)> v, {
  bool closed = false,
  double width = 0,
}) => CadPolyline(
  p0,
  vertices: [for (final (x, y, b) in v) CadPolylineVertex(x, y, bulge: b)],
  closed: closed,
  constantWidth: width,
);

List<(double, double, double)> of(CadPolyline p) => [
  for (final v in p.vertices) (v.x, v.y, v.bulge),
];

/// The largest turn, in radians, between one segment and the next.
double sharpest(CadPolyline p) {
  final v = p.vertices, n = v.length;
  double chord(int i) =>
      math.atan2(v[(i + 1) % n].y - v[i % n].y, v[(i + 1) % n].x - v[i % n].x);
  double half(int i) => 2 * math.atan(v[i % n].bulge);
  var most = 0.0;
  for (var i = p.closed ? 0 : 1; i < (p.closed ? n : n - 1); i++) {
    final arrives = chord(i - 1 + n) + half(i - 1 + n);
    final leaves = chord(i) - half(i);
    final turn = (leaves - arrives + math.pi) % (2 * math.pi) - math.pi;
    most = math.max(most, turn.abs());
  }
  return most;
}

void main() {
  test('asPolyline turns lines and arcs into polylines', () {
    final flat = asPolyline(
      const CadLine(p0, start: CadVec3(1, 2, 7), end: CadVec3(3, 4, 7)),
    )!;
    expect(of(flat), [(1, 2, 0), (3, 4, 0)]);
    expect(flat.elevation, 7);
    expect(flat.is3d, isFalse);
    final sloped = asPolyline(
      const CadLine(p0, start: CadVec3(1, 2, 7), end: CadVec3(3, 4, 9)),
    )!;
    expect(sloped.is3d, isTrue);
    expect([for (final v in sloped.vertices) v.z], [7, 9]);
    final arc = asPolyline(
      const CadArc(
        p0,
        center: CadVec3(0, 0, 3),
        radius: 5,
        startAngle: 0,
        endAngle: math.pi,
      ),
    )!;
    expect(arc.vertices.first.bulge, near(1));
    expect(arc.elevation, 3);
    final same = poly([(0, 0, 0), (1, 1, 0)]);
    expect(asPolyline(same), same);
    expect(
      asPolyline(const CadCircle(p0, center: CadVec3(0, 0), radius: 1)),
      isNull,
    );
    expect(
      asPolyline(
        const CadPolyline(
          p0,
          vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(1, 0)],
          normal: CadVec3(1, 0, 0),
        ),
      ),
      isNull,
    );
  });

  test('closing, opening and width', () {
    final p = poly([(0, 0, 1), (10, 0, 0), (10, 10, 0)]);
    expect(polylineClosed(p, true).closed, isTrue);
    expect(polylineClosed(polylineClosed(p, true), false).closed, isFalse);
    final wide = polylineWidened(
      const CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, bulge: 1, startWidth: 1, endWidth: 2),
          CadPolylineVertex(5, 0),
        ],
      ),
      3,
    );
    expect(wide.constantWidth, 3);
    expect(wide.vertices.first.startWidth, 0);
    expect(wide.vertices.first.bulge, 1);
  });

  test('reversing keeps the shape', () {
    final p = poly([(0, 0, 1), (10, 0, 0), (10, 10, .5)]);
    expect(of(polylineReversed(p)), [(10, 10, 0), (10, 0, -1), (0, 0, 0)]);
    expect(of(polylineReversed(polylineClosed(p, true))), [
      (0, 0, -.5),
      (10, 10, 0),
      (10, 0, -1),
    ]);
    final tapered = polylineReversed(
      const CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, startWidth: 1, endWidth: 2),
          CadPolylineVertex(5, 0),
        ],
      ),
    );
    expect(tapered.vertices.first.startWidth, 2);
    expect(tapered.vertices.first.endWidth, 1);
    final dot = poly([(0, 0, 0)]);
    expect(polylineReversed(dot), dot);
  });

  test('straightening takes the arcs away', () {
    expect(of(polylineStraightened(poly([(0, 0, 1), (10, 0, 0)]))), [
      (0, 0, 0),
      (10, 0, 0),
    ]);
  });

  test('a new vertex leaves the shape and can be moved', () {
    final (p, i) = polylineWithVertex(
      poly([(0, 0, 0), (10, 0, 1), (20, 0, 0)]),
      (15, -8),
    )!;
    expect(i, 2);
    expect(p.vertices, hasLength(4));
    expect(p.vertices[2].x, near(15));
    expect(p.vertices[2].y, near(-5));
    // A half circle is two quarters now.
    expect(p.vertices[1].bulge, near(math.tan(math.pi / 8)));
    expect(p.vertices[2].bulge, near(math.tan(math.pi / 8)));
    final moved = polylineWithVertexAt(p, i, 15, -9);
    expect(moved.vertices[2].y, -9);
    expect(moved.vertices[2].bulge, p.vertices[2].bulge);
    // Not where there is a vertex, nor beyond the end.
    expect(polylineWithVertex(p, (0, 0)), isNull);
    expect(polylineWithVertex(p, (30, 0)), isNull);
    expect(polylineWithVertex(poly([(0, 0, 0)]), (0, 0)), isNull);
  });

  test('a vertex can go, straight between its neighbours', () {
    final p = poly([(0, 0, 1), (10, 0, 1), (20, 0, .5), (30, 0, 0)]);
    expect(of(polylineWithoutVertex(p, (11, 1))!), [
      (0, 0, 0),
      (20, 0, .5),
      (30, 0, 0),
    ]);
    expect(of(polylineWithoutVertex(p, (-1, 0))!).first, (10, 0, 1));
    expect(of(polylineWithoutVertex(p, (31, 0))!).last.$1, 20);
    // The closing segment of a closed one becomes straight.
    final closed = polylineClosed(p, true);
    expect(of(polylineWithoutVertex(closed, (-1, 0))!), [
      (10, 0, 1),
      (20, 0, .5),
      (30, 0, 0),
    ]);
    expect(polylineWithoutVertex(poly([(0, 0, 0), (1, 0, 0)]), (0, 0)), isNull);
    expect(
      polylineWithoutVertex(
        poly([(0, 0, 0), (1, 0, 0), (1, 1, 0)], closed: true),
        (0, 0),
      ),
      isNull,
    );
  });

  group('fitting arcs', () {
    test('passes through the vertices without corners', () {
      for (final closed in [false, true]) {
        final p = poly([
          (0, 0, 0),
          (10, 20, 0),
          (30, 20, 0),
          (40, 0, 0),
          (60, 10, 0),
        ], closed: closed);
        final f = polylineFitted(p)!;
        for (final v in p.vertices) {
          expect(f.vertices.any((w) => w.x == v.x && w.y == v.y), isTrue);
        }
        expect(sharpest(p), greaterThan(1));
        expect(sharpest(f), lessThan(1e-9));
      }
    });

    test('through points on a circle is that circle', () {
      final f = polylineFitted(
        poly([
          for (var i = 0; i < 5; i++)
            (10 * math.cos(i * 1.2), 10 * math.sin(i * 1.2), 0),
        ]),
      )!;
      for (final c in curvesOf(f)) {
        expect(c, isA<CadArcCurve>());
        c as CadArcCurve;
        expect(c.r, closeTo(10, 1e-6));
        expect(c.cx, closeTo(0, 1e-6));
      }
    });

    test('leaves a straight run alone', () {
      final f = polylineFitted(poly([(0, 0, 0), (5, 0, 0), (9, 0, 0)]))!;
      expect(of(f), [(0, 0, 0), (5, 0, 0), (9, 0, 0)]);
    });

    test('turns round where the line goes straight back', () {
      final f = polylineFitted(poly([(0, 0, 0), (10, 0, 0), (0, 0, 0)]))!;
      expect(sharpest(f), lessThan(1e-9));
      expect(f.vertices.every((v) => v.x.isFinite && v.bulge.isFinite), isTrue);
    });

    test('ignores repeated points', () {
      final f = polylineFitted(
        poly([
          (0, 0, 0),
          (0, 0, 0),
          (10, 0, 0),
          (10, 10, 0),
          (0, 0, 0),
        ], closed: true),
      )!;
      expect(f.vertices, hasLength(6));
      expect(f.vertices.every((v) => v.bulge.isFinite), isTrue);
    });

    test('needs three points in one plane', () {
      expect(polylineFitted(poly([(0, 0, 0), (1, 0, 0)])), isNull);
      expect(
        polylineFitted(
          const CadPolyline(
            p0,
            vertices: [
              CadPolylineVertex(0, 0),
              CadPolylineVertex(1, 0),
              CadPolylineVertex(1, 1),
            ],
            is3d: true,
          ),
        ),
        isNull,
      );
    });
  });

  test('splining draws a smooth line towards the vertices', () {
    final p = poly([(0, 0, 0), (0, 10, 0), (10, 10, 0), (10, 0, 0)], width: 2);
    final s = polylineSplined(p)!;
    expect(s.constantWidth, 2);
    expect(of(s).first, (0, 0, 0));
    expect(s.vertices.last.x, near(10));
    // Halfway a cubic is at 1/8, 3/8, 3/8, 1/8 of its points.
    expect(s.vertices.map((v) => v.y).reduce(math.max), near(7.5));
    final round = polylineSplined(polylineClosed(p, true))!;
    expect(round.closed, isTrue);
    final a = round.vertices.first, b = round.vertices.last;
    expect((a.x - b.x).abs() + (a.y - b.y).abs(), greaterThan(1e-3));
    expect(sharpest(round), lessThan(.5));
    expect(polylineSplined(poly([(0, 0, 0), (1, 0, 0)])), isNull);
  });
}
