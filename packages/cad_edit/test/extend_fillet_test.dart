import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: 'A');
const pi = math.pi;

Matcher near(num v, [double eps = 1e-7]) => closeTo(v, eps);

CadLine line(double x0, double y0, double x1, double y1) =>
    CadLine(p0, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadArc arc(double x, double y, double r, double a0, double a1) =>
    CadArc(p0, center: CadVec3(x, y), radius: r, startAngle: a0, endAngle: a1);

CadPolyline poly(List<List<double>> v, {bool closed = false}) => CadPolyline(
  p0,
  vertices: [
    for (final p in v)
      CadPolylineVertex(p[0], p[1], bulge: p.length > 2 ? p[2] : 0),
  ],
  closed: closed,
);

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

/// The corner vertex bulge of a quarter turn.
final q = math.tan(pi / 8);

void main() {
  group('extendEntity', () {
    final wall = curvesOf(line(20, -30, 20, 30));

    test('an arc, from either end, to the first boundary', () {
      final a = arc(0, 0, 5, 0, 1);
      final edges = [
        ...curvesOf(line(-9, 0, 0, 0)),
        ...curvesOf(line(0, -9, 0, 0)),
      ];
      final end = extendEntity(a, edges, 2.7, 4.2) as CadArc;
      expect([end.startAngle, end.endAngle], [0, near(pi)]);
      final start = extendEntity(a, edges, 5, 0.1) as CadArc;
      expect(start.startAngle, near(3 * pi / 2));
      expect(start.endAngle, 1);
      expect(extendEntity(a, wall, 5, 0.1), isNull);
    });

    test('an arc stops short of its own other end', () {
      final a = arc(0, 0, 5, 0, 1);
      expect(extendEntity(a, curvesOf(line(0, 0, 9, 0)), 2.7, 4.2), isNull);
      // A boundary it already crosses is not the next one.
      final edges = curvesOf(line(0, 0, 9, 4));
      expect(extendEntity(a, edges, 2.7, 4.2), isNull);
    });

    test('a polyline ending in lines', () {
      final p = poly([
        [0, 0],
        [10, 0],
        [10, 10],
        [15, 10],
      ]);
      expectVertices(extendEntity(p, wall, 14, 10) as CadPolyline, [
        [0, 0],
        [10, 0],
        [10, 10],
        [20, 10],
      ]);
      final left = curvesOf(line(-4, -5, -4, 5));
      expectVertices(extendEntity(p, left, 1, 0) as CadPolyline, [
        [-4, 0],
        [10, 0],
        [10, 10],
        [15, 10],
      ]);
      expect(extendEntity(p, wall, 1, 0), isNull);
      expect(
        extendEntity(
          poly([
            [0, 0],
            [9, 0],
            [9, 9],
          ], closed: true),
          wall,
          8,
          0,
        ),
        isNull,
      );
    });

    test('a polyline ending in arcs, both ways round', () {
      for (final s in [1.0, -1.0]) {
        // A quarter circle about (10, 5s), to be carried on to a half.
        final p = poly([
          [0, 0],
          [10, 0, q * s],
          [15, 5 * s],
        ]);
        final up = curvesOf(line(10, 0, 10, 20 * s));
        expectVertices(extendEntity(p, up, 15, 4 * s) as CadPolyline, [
          [0, 0],
          [10, 0, s],
          [10, 10 * s],
        ]);
        final back = poly([
          [15, 5 * s, -q * s],
          [10, 0],
          [0, 0],
        ]);
        expectVertices(extendEntity(back, up, 15, 4 * s) as CadPolyline, [
          [10, 10 * s, -s],
          [10, 0],
          [0, 0],
        ]);
      }
    });

    test('keeps height and widths going', () {
      const p = CadPolyline(
        p0,
        vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(10, 0, z: 5)],
        is3d: true,
      );
      final r = extendEntity(p, wall, 9, 0) as CadPolyline;
      expect(r.is3d, isTrue);
      expect([r.vertices.last.x, r.vertices.last.z], [near(20), near(10)]);
      const taper = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, startWidth: 1, endWidth: 2),
          CadPolylineVertex(10, 0),
        ],
      );
      final t = extendEntity(taper, wall, 9, 0) as CadPolyline;
      expect(t.vertices.first.startWidth, 1);
      expect(t.vertices.first.endWidth, near(3));
    });
  });

  group('filletEntities', () {
    test('what it works on', () {
      final a = line(0, 0, 10, 0);
      expect(canFillet(a), isTrue);
      expect(canFillet(const CadPoint(p0, position: CadVec3.zero)), isFalse);
      const flat = CadPolyline(
        p0,
        vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(1, 0)],
        is3d: true,
      );
      expect(canFillet(flat), isFalse);
      expect(filletEntities(a, (1, 0), flat, (1, 0), 1), isNull);
      expect(filletEntities(a, (1, 0), a, (9, 0), 1), isNull);
    });

    test('two lines', () {
      final a = line(0, 0, 10, 0), b = line(12, 2, 12, 10);
      final r = filletEntities(a, (5, 0), b, (12, 8), 2)!;
      expect((r.replace[a] as CadLine).end.x, near(10));
      expect((r.replace[b] as CadLine).start.y, near(2));
      expect((r.add.single as CadArc).center.x, near(10));
      expect(r.remove, isEmpty);
      expect(filletEntities(a, (5, 0), b, (12, 8), 0)!.add, isEmpty);
      expect(filletEntities(a, (5, 0), b, (12, 8), 50), isNull);
    });

    test('a line and an arc, by the side picked', () {
      // The arc rises from (5, 0) to (0, 5); the line runs through its foot.
      final a = line(-20, 0, 20, 0), b = arc(0, 0, 5, -1, pi / 2);
      final out = filletEntities(a, (12, 0), b, (3, 4), 1)!;
      final l = out.replace[a] as CadLine, c = out.replace[b] as CadArc;
      final f = out.add.single as CadArc;
      expect(f.radius, 1);
      expect(f.center.y, near(1));
      expect(math.sqrt(f.center.x * f.center.x + 1), near(6));
      expect([l.start.x, l.end.x], [near(f.center.x), 20]);
      expect(c.endAngle, pi / 2);
      expect(c.startAngle, near(math.atan2(f.center.y, f.center.x)));
      // The other side of the line is inside the arc.
      final inside = filletEntities(a, (0, 0), b, (3, 4), 1)!;
      final g = inside.add.single as CadArc;
      expect(math.sqrt(g.center.x * g.center.x + 1), near(4));
      expect((inside.replace[a] as CadLine).start.x, -20);
      // And below it, what is kept of the arc is its start.
      final below = filletEntities(a, (12, 0), b, (4.2, -2.7), 1)!;
      expect((below.replace[b] as CadArc).startAngle, -1);
      expect((below.add.single as CadArc).center.y, near(-1));
    });

    test('a sharp corner extends arcs and lines', () {
      final a = arc(0, 0, 5, 0.5, 1.5), b = line(9, 0, 7, 0);
      final r = filletEntities(a, (3, 4), b, (8, 0), 0)!;
      final trimmed = r.replace[a] as CadArc;
      expect([trimmed.startAngle, trimmed.endAngle], [near(0), 1.5]);
      expect((r.replace[b] as CadLine).end.x, near(5));
      expect(r.add, isEmpty);
      const circle = CadCircle(p0, center: CadVec3.zero, radius: 5);
      expect(filletEntities(circle, (3, 4), b, (8, 0), 0), isNull);
    });

    test('circles stay whole', () {
      const a = CadCircle(p0, center: CadVec3(0, 0), radius: 5);
      const b = CadCircle(p0, center: CadVec3(20, 0), radius: 5);
      final r = filletEntities(a, (3, 4), b, (17, 4), 10)!;
      expect(r.replace, isEmpty);
      final f = r.add.single as CadArc;
      expect(f.center.x, near(10));
      expect(f.center.y, near(math.sqrt(125)));
      expect(filletEntities(a, (3, 4), b, (17, 4), 1), isNull);
      expect(filletEntities(a, (3, 4), b, (17, 4), 5), isNotNull);

      final l = line(-20, -10, 20, -10);
      final s = filletEntities(l, (15, -10), a, (4, -3), 4)!;
      expect(s.replace.keys, [l]);
      expect((s.replace[l] as CadLine).end.x, 20);
    });

    test('random lines and arcs: smooth and touching', () {
      final r = math.Random(3);
      double at(double m) => m * (2 * r.nextDouble() - 1);
      var made = 0;
      for (var n = 0; n < 2000; n++) {
        CadEntity any() => r.nextBool()
            ? line(at(10), at(10), at(10), at(10))
            : arc(at(5), at(5), 1 + 6 * r.nextDouble(), at(3), at(3));
        (double, double) on(CadEntity e) => switch (e) {
          CadLine(:final start, :final end) => (
            (start.x + end.x) / 2,
            (start.y + end.y) / 2,
          ),
          CadArc(:final center, :final radius) => () {
            var sweep = (e.endAngle - e.startAngle) % (2 * pi);
            if (sweep < 0) sweep += 2 * pi;
            final m = e.startAngle + sweep / 2;
            return (
              center.x + radius * math.cos(m),
              center.y + radius * math.sin(m),
            );
          }(),
          _ => (0, 0),
        };
        final a = any(), b = any(), radius = 0.2 + r.nextDouble();
        final f = filletEntities(a, on(a), b, on(b), radius);
        if (f == null) continue;
        made++;
        final joined = joinEntities([
          f.replace[a]!,
          f.add.single,
          f.replace[b]!,
        ]);
        expect(joined?.$2, hasLength(3), reason: 'pair $n');
        // Smooth where they join: the ends run the same way.
        final v = joined!.$1.vertices, m = v.length;
        double chord(int i) =>
            math.atan2(v[(i + 1) % m].y - v[i].y, v[(i + 1) % m].x - v[i].x);
        double turn(int i) => 2 * math.atan(v[i].bulge);
        var smooth = 0;
        for (var i = 1; i < 3; i++) {
          final gap = chord(i) - turn(i) - chord(i - 1) - turn(i - 1);
          if (math.cos(gap) > 1 - 1e-9) smooth++;
        }
        expect(smooth, 2, reason: 'pair $n');
      }
      expect(made, greaterThan(500));
    });
  });

  group('filletEntities on polylines', () {
    final square = poly([
      [0, 0],
      [10, 0],
      [10, 10],
      [0, 10],
    ], closed: true);

    CadPolyline within(
      CadPolyline e,
      (double, double) a,
      (double, double) b,
      double r,
    ) => filletEntities(e, a, e, b, r)!.replace[e] as CadPolyline;

    test('a corner of a square', () {
      final expected = [
        [0.0, 0.0],
        [8.0, 0.0, q],
        [10.0, 2.0],
        [10.0, 10.0],
        [0.0, 10.0],
      ];
      final r = within(square, (5, 0), (10, 5), 2);
      expect(r.closed, isTrue);
      expectVertices(r, expected);
      expectVertices(within(square, (10, 5), (5, 0), 2), expected);
      // The one where it starts and ends.
      expectVertices(within(square, (5, 0), (0, 5), 2), [
        [2, 0],
        [10, 0],
        [10, 10],
        [0, 10],
        [0, 2, q],
      ]);
      expect(filletEntities(square, (5, 0), square, (10, 5), 11), isNull);
      expect(filletEntities(square, (5, 0), square, (6, 0), 1), isNull);
      expect(filletEntities(square, (5, 0), square, (5, 10), 1), isNull);
    });

    test('all corners until nothing straight is left', () {
      var p = square;
      p = within(p, (4, 0), (10, 4), 5);
      p = within(p, (10, 6), (6, 10), 5);
      expectVertices(p, [
        [0, 0],
        [5, 0, q],
        [10, 5, q],
        [5, 10],
        [0, 10],
      ]);
    });

    test('again with another radius, or none', () {
      final round = within(square, (5, 0), (10, 5), 2);
      expectVertices(within(round, (5, 0), (10, 5), 3), [
        [0, 0],
        [7, 0, q],
        [10, 3],
        [10, 10],
        [0, 10],
      ]);
      expectVertices(within(round, (5, 0), (10, 5), 0), [
        [0, 0],
        [10, 0],
        [10, 10],
        [0, 10],
      ]);
    });

    test('an arc segment, both ways round', () {
      for (final s in [1.0, -1.0]) {
        final d = poly([
          [0, 0],
          [10, 0, s],
          [10, 10 * s],
          [0, 10 * s],
        ]);
        // Already smooth: nowhere for an arc between them.
        expect(filletEntities(d, (5, 0), d, (15, 5 * s), 1), isNull);
        final cap = poly([
          [0, 0],
          [0, 10 * s, -s],
          [10, 10 * s],
          [4, 4 * s],
        ]);
        final r = within(cap, (5, 15 * s), (7, 7 * s), 0.5);
        expect(r.vertices, hasLength(5));
        expect(r.vertices[1].bulge * s, lessThan(0));
        expect(r.vertices[1].bulge.abs(), lessThan(1));
        expect(r.vertices[2].bulge * s, lessThan(0));
        expect(r.vertices.last.x, 4);
      }
    });

    test('the ends of an open one close it', () {
      final u = poly([
        [0, 1],
        [0, 10],
        [10, 10],
        [10, 0],
        [1, 0],
      ]);
      final r = within(u, (0, 5), (5, 0), 2);
      expect(r.closed, isTrue);
      expectVertices(r, [
        [0, 2],
        [0, 10],
        [10, 10],
        [10, 0],
        [2, 0, -q],
      ]);
      final v = poly([
        [0, 0],
        [10, 0],
        [10, 10],
        [20, 10],
        [20, 0],
      ]);
      // Two segments between: not a corner.
      expect(filletEntities(v, (5, 0), v, (20, 5), 1), isNull);
    });

    test('joins a line, an arc or another polyline', () {
      final p = poly([
        [0, 10],
        [0, 0],
        [8, 0],
      ]);
      final l = line(10, 9, 10, 1);
      for (final swap in [false, true]) {
        final r = swap
            ? filletEntities(l, (10, 5), p, (5, 0), 2)!
            : filletEntities(p, (5, 0), l, (10, 5), 2)!;
        expect(r.remove, [l]);
        expect(r.add, isEmpty);
        final joined = r.replace[p] as CadPolyline;
        expect(joined.closed, isFalse);
        final forward = [
          [0.0, 10.0],
          [0.0, 0.0],
          [8.0, 0.0, q],
          [10.0, 2.0],
          [10.0, 9.0],
        ];
        expectVertices(
          joined,
          swap
              ? [
                  [10, 9],
                  [10, 2, -q],
                  [8, 0],
                  [0, 0],
                  [0, 10],
                ]
              : forward,
        );
      }
      final other = poly([
        [10, 1],
        [10, 9],
        [20, 9],
      ]);
      final r = filletEntities(p, (5, 0), other, (10, 5), 0)!;
      expectVertices(r.replace[p] as CadPolyline, [
        [0, 10],
        [0, 0],
        [10, 0],
        [10, 9],
        [20, 9],
      ]);
      final low = arc(15, 0, 5, pi / 2, 0.9 * pi);
      final t = filletEntities(p, (5, 0), low, (12, 4), 0.5)!;
      final j = t.replace[p] as CadPolyline;
      expect(t.remove, [low]);
      expect(j.vertices, hasLength(5));
      expect([j.vertices.last.x, j.vertices.last.y], [near(15), near(5)]);
    });

    test('with a circle only the polyline changes', () {
      final p = poly([
        [20, 10],
        [20, 0],
        [0, 0],
      ]);
      const c = CadCircle(p0, center: CadVec3(-5, 6), radius: 4);
      final r = filletEntities(p, (5, 0), c, (-2, 3.4), 3)!;
      expect(r.replace.keys, [p]);
      expect(r.add.single, isA<CadArc>());
      expect((r.replace[p] as CadPolyline).vertices.first.x, 20);
      final first = poly([
        [0, 0],
        [20, 0],
        [20, 10],
      ]);
      final s = filletEntities(c, (-2, 3.4), first, (5, 0), 3)!;
      expect((s.replace[first] as CadPolyline).vertices.last.y, 10);
    });

    test('a middle segment, a closed one or another height', () {
      final p = poly([
        [0, 10],
        [0, 0],
        [8, 0],
        [8, 10],
      ]);
      final l = line(12, 9, 12, 1);
      expect(filletEntities(p, (5, 0), l, (12, 5), 1), isNull);
      expect(filletEntities(square, (5, 0), l, (12, 5), 1), isNull);
      final high = CadPolyline(
        p0,
        vertices: poly([
          [0, 0],
          [8, 0],
        ]).vertices,
        elevation: 4,
      );
      expect(filletEntities(high, (5, 0), l, (12, 5), 1), isNull);
    });
  });

  test('an arc contains its start despite rounding', () {
    const a = CadArcCurve(0, 0, 1, 1, 2);
    expect(a.contains(1 - 1e-12), isTrue);
    expect(a.contains(0.9), isFalse);
  });
}
