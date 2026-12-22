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

    test('a 3D polyline keeps its heights', () {
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, z: 1),
          CadPolylineVertex(4, 0, z: 5),
          CadPolylineVertex(4, 4, z: 9),
        ],
        closed: true,
        is3d: true,
      );
      final out = explodeEntity(pl, CadDrawing())!.cast<CadLine>();
      expect(
        [for (final l in out) (l.start.z, l.end.z)],
        [(1.0, 5.0), (5.0, 9.0), (9.0, 1.0)],
      );
      expect(out.last.end, const CadVec3(0, 0, 1));
    });

    test('a polyline drawn in another plane stays in it', () {
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(4, 0, bulge: 1),
          CadPolylineVertex(4, 4),
        ],
        elevation: 2,
        normal: CadVec3(1, 0, 0),
      );
      final out = explodeEntity(pl, CadDrawing())!;
      // Its X axis is world Y, and its elevation is along world X.
      expect((out[0] as CadLine).end, const CadVec3(2, 4, 0));
      expect((out[1] as CadArc).normal, pl.normal);
      expect((out[1] as CadArc).center.z, 2);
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

    double round(double v) => (v * 1e9).round() / 1e9;
    List<List<(double, double)>> points(List<CadEntity> pieces) => [
      for (final p in pieces.cast<CadPolyline>())
        [for (final v in p.vertices) (round(v.x), round(v.y))],
    ];
    CadSegment vertical(double x) => CadSegment(x, -50, x, 50);

    test('an open polyline', () {
      const pl = CadPolyline(
        CadEntityProps(layer: 'P'),
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(10, 10),
          CadPolylineVertex(20, 10),
        ],
        elevation: 3,
      );
      // The gap spans a corner.
      final out = trimEntity(pl, [vertical(4), vertical(16)], 10, 5)!;
      expect(points(out), [
        [(0.0, 0.0), (4.0, 0.0)],
        [(16.0, 10.0), (20.0, 10.0)],
      ]);
      final first = out.first as CadPolyline;
      expect((first.props.layer, first.elevation), ('P', 3.0));
      expect(first.closed, isFalse);
      // Beyond the last cut, and before the first.
      expect(points(trimEntity(pl, [vertical(4)], 19, 11)!), [
        [(0.0, 0.0), (4.0, 0.0)],
      ]);
      expect(points(trimEntity(pl, [vertical(4)], 1, 1)!), [
        [(4.0, 0.0), (10.0, 0.0), (10.0, 10.0), (20.0, 10.0)],
      ]);
      // An edge through a vertex cuts there once.
      const corner = CadSegment(5, 5, 15, -5);
      expect(points(trimEntity(pl, [corner], 5, 0)!), [
        [(10.0, 0.0), (10.0, 10.0), (20.0, 10.0)],
      ]);
      // Touching an end cuts nothing off.
      expect(trimEntity(pl, [vertical(0)], 5, 0), isNull);
      expect(trimEntity(pl, [vertical(30)], 5, 0), isNull);
    });

    test('a closed polyline opens', () {
      const rect = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(10, 0),
          CadPolylineVertex(10, 10),
          CadPolylineVertex(0, 10),
        ],
        closed: true,
      );
      final cuts = [vertical(4), vertical(6)];
      List<List<(double, double)>> trim(double x, double y) =>
          points(trimEntity(rect, cuts, x, y)!);
      // The gap is in one side: the rest runs on through the start.
      expect(trim(5, 0), [
        [
          (6.0, 0.0),
          (10.0, 0.0),
          (10.0, 10.0),
          (0.0, 10.0),
          (0.0, 0.0),
          (4.0, 0.0),
        ],
      ]);
      // The gap holds the start, picked on either side of it.
      final right = [(4.0, 0.0), (10.0, 0.0), (10.0, 10.0), (4.0, 10.0)];
      expect(trim(0, 5), [right]);
      expect(trim(1, 0), [right]);
      // An edge through opposite corners, one of them the start.
      expect(
        points(trimEntity(rect, [const CadSegment(-1, -1, 11, 11)], 10, 5)!),
        [
          [(10.0, 10.0), (0.0, 10.0), (0.0, 0.0)],
        ],
      );
      // One crossing doesn't bound a piece.
      expect(trimEntity(rect, [const CadSegment(5, -5, 5, 5)], 5, 0), isNull);
    });

    test('polyline arcs, both ways round', () {
      for (final bulge in [1.0, -1.0]) {
        final pl = CadPolyline(
          p0,
          vertices: [
            CadPolylineVertex(0, 0, bulge: bulge),
            const CadPolylineVertex(4, 0),
          ],
        );
        final out = trimEntity(pl, [vertical(2)], 0.5, -bulge)!;
        final left = (out.single as CadPolyline).vertices;
        // The second half: a quarter circle from the middle.
        expect(left.first.x, near(2));
        expect(left.first.y, near(-2 * bulge));
        expect(left.first.bulge, near(bulge * math.tan(math.pi / 8)));
        expect(left.last.x, 4);
        final arc = curvesOf(out.single).single as CadArcCurve;
        expect(arc.cx, near(2));
        expect(arc.cy, near(0));
        expect(arc.r, near(2));
      }
    });

    test('polyline heights and widths carry over', () {
      const path = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, z: 10),
          CadPolylineVertex(10, 0, z: 20),
        ],
        is3d: true,
      );
      final low = trimEntity(path, [vertical(3)], 9, 0)!.single as CadPolyline;
      expect(low.is3d, isTrue);
      expect(low.vertices.last.z, near(13));
      const arrow = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0, startWidth: 1, endWidth: 5),
          CadPolylineVertex(10, 0),
        ],
      );
      final tip = trimEntity(arrow, [vertical(5)], 1, 0)!.single as CadPolyline;
      expect(tip.vertices.first.startWidth, near(3));
      expect(tip.vertices.first.endWidth, near(5));
    });

    test('polylines at map coordinates cut cleanly at a vertex', () {
      const x = 334567.123, y = 6250123.456;
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(x, y),
          CadPolylineVertex(x + 1.1, y + 0.7),
          CadPolylineVertex(x + 2.3, y + 0.1),
        ],
      );
      final edge = [
        const CadSegment(x + 1.1 - 0.3, y + 0.7 - 1.7, x + 1.4, y + 2.4),
      ];
      final out = trimEntity(pl, edge, x + 0.2, y)!.single as CadPolyline;
      expect(out.vertices, hasLength(2));
      expect(out.vertices.first.x, x + 1.1);
    });

    test('a repeated vertex is harmless', () {
      const pl = CadPolyline(
        p0,
        vertices: [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(5, 0, bulge: 1),
          CadPolylineVertex(5, 0),
          CadPolylineVertex(10, 0),
        ],
      );
      expect(points(trimEntity(pl, [vertical(7)], 9, 0)!), [
        [(0.0, 0.0), (5.0, 0.0), (5.0, 0.0), (7.0, 0.0)],
      ]);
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
