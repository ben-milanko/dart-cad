import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps(layer: '0');
Matcher near(double v) => closeTo(v, 1e-9);

CadLine line(double x0, double y0, double x1, double y1) =>
    CadLine(p0, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

List<(double, double)> points(CadEntity e) => [
  // Rounded: a cut point is a sum of fractions of its segment.
  for (final v in (e as CadPolyline).vertices)
    ((v.x * 1e9).round() / 1e9, (v.y * 1e9).round() / 1e9),
];

void main() {
  group('break a line', () {
    test('between two points, in either order', () {
      for (final (a, b) in [
        ((2.0, 1.0), (6.0, -1.0)),
        ((6.0, 0.0), (2.0, 0.0)),
      ]) {
        final r = breakEntity(line(0, 0, 10, 0), a, b)!.cast<CadLine>();
        expect(r, hasLength(2));
        expect((r[0].start.x, r[0].end.x), (0, 2));
        expect((r[1].start.x, r[1].end.x), (6, 10));
      }
    });

    test('past its end keeps one piece', () {
      final r = breakEntity(line(0, 0, 10, 0), (4, 0), (20, 0))!;
      expect((r.single as CadLine).end.x, 4);
    });

    test('at one point splits it', () {
      final r = breakEntity(line(0, 0, 10, 0), (4, 0), (4, 0))!;
      expect((r[0] as CadLine).end.x, near(4));
      expect((r[1] as CadLine).start.x, near(4));
    });

    test('keeps the height of a sloping line', () {
      const l = CadLine(p0, start: CadVec3.zero, end: CadVec3(10, 0, 5));
      final r = breakEntity(l, (4, 0), (4, 0))!;
      expect((r[0] as CadLine).end.z, near(2));
    });

    test('nothing to do', () {
      final l = line(0, 0, 10, 0);
      expect(breakEntity(l, (-1, 0), (11, 0)), isNull);
      expect(breakEntity(l, (10, 0), (12, 0)), isNull);
      expect(breakEntity(l, (0, 0), (0, 0)), isNull);
    });
  });

  group('break a circle', () {
    const c = CadCircle(p0, center: CadVec3(1, 1), radius: 5);
    test('counter-clockwise from the first point to the second', () {
      final a = breakEntity(c, (6, 1), (1, 6))!.single as CadArc;
      expect(a.startAngle, near(math.pi / 2));
      expect(a.endAngle, near(0));
      expect(a.radius, 5);
      final b = breakEntity(c, (1, 6), (6, 1))!.single as CadArc;
      expect(b.startAngle, near(0));
      expect(b.endAngle, near(math.pi / 2));
    });

    test('not at one point', () {
      expect(breakEntity(c, (6, 1), (6, 1)), isNull);
    });
  });

  group('break an arc', () {
    // The left half.
    const a = CadArc(
      p0,
      center: CadVec3.zero,
      radius: 2,
      startAngle: math.pi / 2,
      endAngle: 3 * math.pi / 2,
    );
    test('in the middle', () {
      final r = breakEntity(a, (-2, 2), (-2, -2))!.cast<CadArc>();
      expect(r, hasLength(2));
      expect(r[0].startAngle, math.pi / 2);
      expect(r[0].endAngle, near(3 * math.pi / 4));
      expect(r[1].startAngle, near(5 * math.pi / 4));
      expect(r[1].endAngle, 3 * math.pi / 2);
    });

    test('a point off it counts as the nearer end', () {
      final up = breakEntity(a, (-2, 0), (1, 2))!.single as CadArc;
      expect(up.startAngle, near(math.pi));
      final down = breakEntity(a, (-2, 0), (1, -2))!.single as CadArc;
      expect(down.endAngle, near(math.pi));
    });
  });

  group('break an ellipse', () {
    const e = CadEllipse(
      p0,
      center: CadVec3(1, 0),
      majorAxis: CadVec3(0, 4),
      ratio: 0.5,
    );
    test('a full one loses the part counter-clockwise', () {
      // Top to left: a quarter from the major axis.
      final r = breakEntity(e, (1, 4), (-1, 0))!.single as CadEllipse;
      expect(r.startParam, near(math.pi / 2));
      expect(r.endParam, near(2 * math.pi));
      final s = breakEntity(e, (-1, 0), (1, -4))!.single as CadEllipse;
      expect(s.startParam, near(math.pi));
      expect(s.endParam, near(math.pi * 5 / 2));
      expect(breakEntity(e, (1, 4), (1, 4)), isNull);
    });

    test('part of one', () {
      const half = CadEllipse(
        p0,
        center: CadVec3(1, 0),
        majorAxis: CadVec3(0, 4),
        ratio: 0.5,
        endParam: math.pi,
      );
      final r = breakEntity(half, (-1, 0), (-1, 0))!.cast<CadEllipse>();
      expect(r[0].endParam, near(math.pi / 2));
      expect(r[1].startParam, near(math.pi / 2));
      expect(r[1].endParam, near(math.pi));
    });
  });

  group('break a polyline', () {
    const v = [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(10, 0),
      CadPolylineVertex(10, 10),
      CadPolylineVertex(0, 10),
    ];
    test('open', () {
      const p = CadPolyline(p0, vertices: v);
      final r = breakEntity(p, (4, 0), (10, 5))!;
      expect(points(r[0]), [(0, 0), (4, 0)]);
      expect(points(r[1]), [(10, 5), (10, 10), (0, 10)]);
    });

    test('closed loses the shorter way round', () {
      const p = CadPolyline(p0, vertices: v, closed: true);
      final inner = breakEntity(p, (4, 0), (7, 0))!.single as CadPolyline;
      expect(inner.closed, isFalse);
      expect(points(inner), [
        (7, 0),
        (10, 0),
        (10, 10),
        (0, 10),
        (0, 0),
        (4, 0),
      ]);
      // Across the start vertex.
      final over = breakEntity(p, (2, 0), (0, 2))!.single;
      expect(points(over), [(2, 0), (10, 0), (10, 10), (0, 10), (0, 2)]);
    });

    test('closed at one point opens there', () {
      const p = CadPolyline(p0, vertices: v, closed: true);
      final r = breakEntity(p, (5, 0), (5, 0))!.single as CadPolyline;
      expect(r.closed, isFalse);
      expect(points(r).first, (5, 0));
      expect(points(r).last, (5, 0));
      expect(r.vertices, hasLength(6));
      // The start vertex is both ends.
      final s = breakEntity(p, (0, 0), (0, 0))!.single;
      expect(points(s), [(0, 0), (10, 0), (10, 10), (0, 10), (0, 0)]);
    });

    test('measures bulges by their arcs', () {
      // A half disc: 20 across, about 31.4 round.
      const p = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(-10, 0),
          CadPolylineVertex(10, 0, bulge: 1),
        ],
        closed: true,
      );
      final r = breakEntity(p, (-10, 0), (10, 0))!.single as CadPolyline;
      expect(r.vertices.first.bulge, near(1));
      expect(points(r).first, (10, 0));
    });
  });

  test('what BREAK works on', () {
    expect(canBreak(line(0, 0, 1, 0)), isTrue);
    expect(
      canBreak(
        const CadEllipse(
          p0,
          center: CadVec3.zero,
          majorAxis: CadVec3(1, 0),
          ratio: 1,
        ),
      ),
      isTrue,
    );
    const point = CadPoint(p0, position: CadVec3.zero);
    expect(canBreak(point), isFalse);
    expect(breakEntity(point, (0, 0), (1, 0)), isNull);
  });

  group('chamfer', () {
    final a = line(0, 0, 10, 0), b = line(12, 2, 12, 10);
    test('cuts each line by its distance from the corner', () {
      final (l1, l2, edge) = chamferLines(a, (5, 0), b, (12, 8), 3, 4)!;
      expect(l1.start.x, 0);
      expect(l1.end.x, near(9));
      expect(l2.start.y, near(4));
      expect(l2.end.y, 10);
      expect(edge!.start, l1.end);
      expect(edge.end, l2.start);
    });

    test('0 and 0 make a corner', () {
      final (l1, l2, edge) = chamferLines(a, (5, 0), b, (12, 8), 0, 0)!;
      expect(edge, isNull);
      expect(l1.end, const CadVec3(12, 0));
      expect(l2.start, const CadVec3(12, 0));
    });

    test('keeps the sides that were picked', () {
      final x = line(-10, 0, 10, 0), y = line(0, -10, 0, 10);
      final (l1, l2, _) = chamferLines(x, (-5, 0), y, (0, -5), 2, 2)!;
      expect(l1.start.x, -10);
      expect(l1.end.x, near(-2));
      expect(l2.start.y, near(-2));
      expect(l2.end.y, -10);
    });

    test('too far, parallel', () {
      expect(chamferLines(a, (5, 0), b, (12, 8), 12, 1), isNull);
      expect(chamferLines(a, (5, 0), b, (12, 8), 1, 10), isNull);
      expect(chamferLines(a, (5, 0), line(0, 5, 10, 5), (5, 5), 1, 1), isNull);
    });
  });
}
