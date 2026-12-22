import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

CadLine line(double x0, double y0, double x1, double y1) =>
    CadLine(p0, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

Matcher near(double v) => closeTo(v, 1e-9);

void main() {
  group('intersect', () {
    test('lines, circles, arcs', () {
      const a = CadSegment(0, 0, 10, 0);
      const b = CadSegment(5, -5, 5, 5);
      expect(intersect(a, b).single, (5.0, 0.0));
      expect(intersect(a, const CadSegment(20, -5, 20, 5)), isEmpty);
      expect(
        intersect(a, const CadSegment(20, -5, 20, 5), boundedA: false),
        hasLength(1),
      );
      expect(intersect(a, const CadSegment(0, 1, 10, 1)), isEmpty);
      const c = CadArcCurve(5, 0, 2, 0, 2 * math.pi);
      final lc = intersect(a, c);
      expect(lc.map((p) => p.$1).toList()..sort(), [3.0, 7.0]);
      expect(intersect(c, a), hasLength(2));
      // Tangent.
      expect(intersect(const CadSegment(0, 2, 10, 2), c), hasLength(1));
      // Upper half arc only meets the line y=1 twice, lower half not at all.
      const upper = CadArcCurve(5, 0, 2, 0, math.pi);
      const lower = CadArcCurve(5, 0, 2, math.pi, math.pi);
      expect(intersect(const CadSegment(0, 1, 10, 1), upper), hasLength(2));
      expect(intersect(const CadSegment(0, 1, 10, 1), lower), isEmpty);
      // Circles.
      const c2 = CadArcCurve(8, 0, 2, 0, 2 * math.pi);
      expect(intersect(c, c2), hasLength(2));
      expect(
        intersect(c, const CadArcCurve(20, 0, 1, 0, 2 * math.pi)),
        isEmpty,
      );
      expect(intersect(c, const CadArcCurve(5, 0, 1, 0, 2 * math.pi)), isEmpty);
      expect(
        intersect(c, const CadArcCurve(9, 0, 2, 0, 2 * math.pi)),
        hasLength(1),
      );
      expect(intersect(const CadSegment(1, 1, 1, 1), c), isEmpty);
    });

    test('curvesOf', () {
      expect(curvesOf(line(0, 0, 1, 1)).single, isA<CadSegment>());
      expect(
        curvesOf(const CadCircle(p0, center: CadVec3.zero, radius: 1)).single,
        isA<CadArcCurve>(),
      );
      final arc =
          curvesOf(
                const CadArc(
                  p0,
                  center: CadVec3.zero,
                  radius: 1,
                  startAngle: 3,
                  endAngle: 1,
                ),
              ).single
              as CadArcCurve;
      expect(arc.sweep, near(2 * math.pi - 2));
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, bulge: 1),
          CadPolylineVertex(2, 0, bulge: -1),
          CadPolylineVertex(4, 0),
        ],
        closed: true,
      );
      final cs = curvesOf(pl);
      expect(cs, hasLength(3));
      final semi = cs[0] as CadArcCurve;
      expect((semi.cx, semi.r), (1.0, 1.0));
      expect(semi.cy, near(0));
      // Positive bulge runs counter-clockwise from (0,0) to (2,0): below.
      expect(semi.contains(-math.pi / 2), isTrue);
      expect(semi.contains(math.pi / 2), isFalse);
      final semi2 = cs[1] as CadArcCurve;
      expect(semi2.contains(math.pi / 2), isTrue);
      // Bulge > 1: more than a semicircle.
      final big =
          curvesOf(
                const CadPolyline(
                  p0,
                  vertices: [
                    CadPolylineVertex(0, 0, bulge: 2),
                    CadPolylineVertex(2, 0),
                  ],
                ),
              ).single
              as CadArcCurve;
      expect(big.sweep, greaterThan(math.pi));
      expect(curvesOf(const CadPoint(p0, position: CadVec3.zero)), isEmpty);
    });
  });

  group('explode', () {
    test('a block reference places its content', () {
      final d = CadDrawing(
        blocks: {
          'B': CadBlock(
            'B',
            basePoint: const CadVec3(1, 0),
            entities: [
              CadLine(
                const CadEntityProps(color: CadColor.byBlock),
                start: const CadVec3(1, 0),
                end: const CadVec3(2, 0),
              ),
              const CadCircle(
                CadEntityProps(layer: 'X'),
                center: CadVec3(1, 0),
                radius: 1,
              ),
            ],
          ),
        },
      );
      const ins = CadInsert(
        CadEntityProps(layer: 'L', color: CadIndexColor(3)),
        block: 'B',
        position: CadVec3(10, 10),
        scale: CadVec3(2, 2, 2),
        rotation: math.pi / 2,
        columns: 2,
        columnSpacing: 5,
        attributes: [
          CadText(p0, text: 'A', position: CadVec3.zero, height: 1),
          CadAttribute(
            p0,
            tag: 'SECRET',
            text: 'B',
            position: CadVec3.zero,
            height: 1,
            hidden: true,
          ),
        ],
      );
      final out = explodeEntity(ins, d)!;
      expect(out, hasLength(5));
      final l = out[0] as CadLine;
      expect(l.props.layer, 'L');
      expect(l.props.color, const CadIndexColor(3));
      expect((l.start.x, l.start.y), (10.0, 10.0));
      expect(l.end.x, near(10));
      expect(l.end.y, near(12));
      final c = out[1] as CadCircle;
      expect(c.props.layer, 'X');
      expect(c.radius, near(2));
      // Second column, 5 units along the rotated X axis.
      expect((out[2] as CadLine).start.y, near(15));
      expect(out.last, isA<CadText>());
      expect(
        explodeEntity(
          const CadInsert(p0, block: 'NONE', position: CadVec3.zero),
          d,
        ),
        isNull,
      );
      expect(
        explodeEntity(
          const CadInsert(
            p0,
            block: 'B',
            position: CadVec3.zero,
            scale: CadVec3(1, 2, 1),
          ),
          d,
        ),
        isNull,
      );
    });

    test('a polyline becomes lines and arcs', () {
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(4, 0, bulge: 1),
          CadPolylineVertex(4, 4),
        ],
        elevation: 2,
      );
      final out = explodeEntity(pl, CadDrawing())!;
      expect(out[0], isA<CadLine>());
      expect((out[0] as CadLine).start.z, 2);
      final a = out[1] as CadArc;
      expect(a.radius, near(2));
      expect(a.center.x, near(4));
      expect(a.center.y, near(2));
      expect(explodeEntity(line(0, 0, 1, 1), CadDrawing()), isNull);
    });
  });

  group('trim', () {
    final edges = [
      const CadSegment(3, -5, 3, 5),
      const CadSegment(7, -5, 7, 5),
    ];
    test('a line between two edges', () {
      final out = trimEntity(line(0, 0, 10, 0), edges, 5, 0)!;
      expect(out, hasLength(2));
      expect((out[0] as CadLine).end.x, near(3));
      expect((out[1] as CadLine).start.x, near(7));
      final end = trimEntity(line(0, 0, 10, 0), edges, 9, 0)!;
      expect((end.single as CadLine).end.x, near(7));
      final start = trimEntity(line(0, 0, 10, 0), edges, 1, 0)!;
      expect((start.single as CadLine).start.x, near(3));
      expect(trimEntity(line(0, 10, 10, 10), edges, 5, 10), isNull);
      expect(
        trimEntity(const CadPoint(p0, position: CadVec3.zero), edges, 0, 0),
        isNull,
      );
    });

    test('a circle becomes an arc', () {
      const c = CadCircle(p0, center: CadVec3(5, 0), radius: 3);
      final out = trimEntity(c, [const CadSegment(5, -10, 5, 10)], 8, 0)!;
      final a = out.single as CadArc;
      // The right half (through angle 0) is gone: the left half remains.
      expect(a.startAngle, near(math.pi / 2));
      expect(a.endAngle, near(3 * math.pi / 2));
      expect(trimEntity(c, [const CadSegment(0, 10, 10, 10)], 8, 0), isNull);
    });

    test('an arc between cuts', () {
      const a = CadArc(
        p0,
        center: CadVec3.zero,
        radius: 2,
        startAngle: 0,
        endAngle: math.pi,
      );
      final cut = [const CadSegment(0, -5, 0, 5)];
      final right = trimEntity(a, cut, 1.5, 1)!.single as CadArc;
      expect(right.startAngle, near(math.pi / 2));
      expect(right.endAngle, near(math.pi));
      final left = trimEntity(a, cut, -1.5, 1)!.single as CadArc;
      expect(left.endAngle, near(math.pi / 2));
      expect(trimEntity(a, [const CadSegment(5, -5, 5, 5)], 1, 1), isNull);
    });
  });

  test('extend a line to the nearest boundary', () {
    final edges = [
      const CadSegment(15, -5, 15, 5),
      const CadSegment(12, -5, 12, 5),
      const CadSegment(-4, -5, -4, 5),
    ];
    final e = extendEntity(line(0, 0, 10, 0), edges, 9, 0) as CadLine;
    expect(e.end.x, near(12));
    final s = extendEntity(line(0, 0, 10, 0), edges, 1, 0) as CadLine;
    expect(s.start.x, near(-4));
    expect(
      extendEntity(line(0, 20, 10, 20), [const CadSegment(0, 0, 1, 0)], 9, 20),
      isNull,
    );
    expect(
      extendEntity(const CadPoint(p0, position: CadVec3.zero), edges, 0, 0),
      isNull,
    );
  });

  group('fillet', () {
    final a = line(0, 0, 10, 0);
    final b = line(12, 2, 12, 10);
    test('radius 0 makes a corner', () {
      final (l1, l2, arc) = filletLines(a, (5, 0), b, (12, 8), 0)!;
      expect(arc, isNull);
      expect((l1.end.x, l1.end.y), (12.0, 0.0));
      expect((l2.start.x, l2.start.y), (12.0, 0.0));
      expect(l1.start.x, 0);
      expect(l2.end.y, 10);
    });

    test('a radius rounds the corner', () {
      final (l1, l2, arc) = filletLines(a, (5, 0), b, (12, 8), 2)!;
      expect(l1.end.x, near(10));
      expect(l2.start.y, near(2));
      expect(arc!.center.x, near(10));
      expect(arc.center.y, near(2));
      expect(arc.radius, 2);
      expect(arc.startAngle, near(3 * math.pi / 2));
      expect(arc.endAngle, near(0));
    });

    test('too big, parallel', () {
      expect(filletLines(a, (5, 0), b, (12, 8), 20), isNull);
      expect(filletLines(a, (5, 0), line(0, 5, 10, 5), (5, 5), 1), isNull);
    });
  });

  test('arrays', () {
    final r = rectangularArray([line(0, 0, 1, 0)], 2, 3, 10, 5);
    expect(r, hasLength(5));
    expect((r.last as CadLine).start, const CadVec3(20, 5));
    final p = polarArray([line(1, 0, 2, 0)], 0, 0, 4, 2 * math.pi);
    expect(p, hasLength(3));
    expect((p[0] as CadLine).start.y, near(1));
    final half = polarArray([line(1, 0, 2, 0)], 0, 0, 3, math.pi);
    expect((half.last as CadLine).start.x, near(-1));
    expect(polarArray([line(1, 0, 2, 0)], 0, 0, 1, math.pi), isEmpty);
  });

  group('hatch', () {
    test('loops of closed objects', () {
      const rect = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, bulge: 0.2),
          CadPolylineVertex(4, 0),
          CadPolylineVertex(4, 4),
        ],
        closed: true,
      );
      expect(hatchLoopOf(rect)!.first.bulge, 0.2);
      final circle = hatchLoopOf(
        const CadCircle(p0, center: CadVec3(5, 5), radius: 2),
      )!;
      expect(circle.map((v) => (v.x, v.bulge)), [(3.0, 1.0), (7.0, 1.0)]);
      expect(hatchLoopOf(line(0, 0, 1, 1)), isNull);
      expect(
        hatchLoopOf(
          const CadPolyline(
            p0,
            vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(1, 0)],
          ),
        ),
        isNull,
      );
    });

    test('patterns', () {
      final loop = hatchLoopOf(
        const CadCircle(p0, center: CadVec3.zero, radius: 1),
      )!;
      expect(hatchFor(p0, loop, CadHatchPattern.solid, 1).solid, isTrue);
      final lines = hatchFor(p0, loop, CadHatchPattern.lines, 2);
      expect(lines.patternLines.single.offset.length, near(2));
      expect(
        hatchFor(p0, loop, CadHatchPattern.cross, 1).patternLines,
        hasLength(2),
      );
    });
  });

  group('stretch', () {
    test('moves only the points inside the window', () {
      final l = stretchEntity(line(0, 0, 10, 0), 8, -1, 12, 1, 5, 2) as CadLine;
      expect(l.start, CadVec3.zero);
      expect(l.end, const CadVec3(15, 2));
      final whole =
          stretchEntity(line(0, 0, 10, 0), -1, -1, 11, 1, 1, 1) as CadLine;
      expect(whole.start, const CadVec3(1, 1));
      expect(stretchEntity(line(0, 0, 10, 0), 20, 20, 30, 30, 1, 1), isNull);
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(10, 10),
        ],
      );
      final s = stretchEntity(pl, 9, -1, 11, 11, 3, 0) as CadPolyline;
      expect(s.vertices.map((v) => v.x), [0, 13, 13]);
    });

    test('circles and text move when their centre or insertion is inside', () {
      const c = CadCircle(p0, center: CadVec3(5, 5), radius: 3);
      expect((stretchEntity(c, 4, 4, 6, 6, 1, 0) as CadCircle).center.x, 6);
      expect(stretchEntity(c, 7.5, 4, 9, 6, 1, 0), isNull);
      const t = CadText(p0, text: 'x', position: CadVec3(1, 1), height: 1);
      expect(
        (stretchEntity(t, 0, 0, 2, 2, 1, 1) as CadText).position,
        const CadVec3(2, 2),
      );
      expect(
        stretchEntity(const CadHatch(p0, loops: []), 0, 0, 1, 1, 1, 1),
        isNull,
      );
    });
  });

  group('join', () {
    test('lines and an arc into one polyline, in any direction', () {
      final a = line(0, 0, 10, 0);
      final b = line(10, 10, 10, 0); // reversed
      const arc = CadArc(
        p0,
        center: CadVec3(5, 10),
        radius: 5,
        startAngle: 0,
        endAngle: math.pi,
      );
      final c = line(0, 10, 0, 0);
      final (pl, used) = joinEntities([a, b, arc, c])!;
      expect(used, hasLength(4));
      expect(pl.closed, isTrue);
      expect(pl.vertices, hasLength(4));
      // The arc runs counter-clockwise from (10,10) to (0,10): bulge 1.
      final i = pl.vertices.indexWhere((v) => v.x == 10 && v.y == 10);
      expect(pl.vertices[i].bulge, near(1));
      // Shape matches the pieces: total drawn length.
      expect(curvesOf(pl), hasLength(4));
    });

    test('prepends at the start and reverses arcs', () {
      const arc = CadArc(
        p0,
        center: CadVec3(0, 0),
        radius: 1,
        startAngle: 0,
        endAngle: math.pi / 2,
      );
      // Line ending at the arc's start, listed after it.
      final (pl, _) = joinEntities([arc, line(5, 0, 1, 0)])!;
      expect(pl.closed, isFalse);
      expect(pl.vertices.first.x, 5);
      expect(pl.vertices[1].bulge, near(math.tan(math.pi / 8)));
      final (pr, _) = joinEntities([arc, line(1, 0, 5, 0)])!;
      expect(pr.vertices.first.x, 5);
      final (pe, _) = joinEntities([arc, line(-3, 1, 0, 1)])!;
      expect(pe.vertices.last.x, -3);
      expect(pe.vertices[pe.vertices.length - 2].bulge, 0);
    });

    test('nothing to join', () {
      expect(joinEntities([line(0, 0, 1, 0)]), isNull);
      expect(joinEntities([line(0, 0, 1, 0), line(5, 5, 6, 6)]), isNull);
      expect(
        joinEntities([
          line(0, 0, 1, 0),
          const CadPoint(p0, position: CadVec3.zero),
        ]),
        isNull,
      );
    });
  });
}
