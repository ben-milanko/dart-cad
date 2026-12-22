import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadLine line(
  double x0,
  double y0,
  double x1,
  double y1, [
  String layer = '0',
]) => CadLine(
  CadEntityProps(layer: layer),
  start: CadVec3(x0, y0),
  end: CadVec3(x1, y1),
);

CadCircle circle(double x, double y, double r) =>
    CadCircle(_p, center: CadVec3(x, y), radius: r);

CadPolyline rect(double x0, double y0, double x1, double y1) => CadPolyline(
  _p,
  vertices: [
    CadPolylineVertex(x0, y0),
    CadPolylineVertex(x1, y0),
    CadPolylineVertex(x1, y1),
    CadPolylineVertex(x0, y1),
  ],
  closed: true,
);

CadRegionFinder finder(
  List<CadEntity?> es, {
  List<CadBlock> blocks = const [],
  bool Function(String)? include,
}) => CadRegionFinder(
  es,
  CadDrawing(blocks: {for (final b in blocks) b.name: b}),
  include: include,
);

void main() {
  group('an area is closed in by', () {
    test('lines that meet end to end', () {
      final f = finder([
        line(0, 0, 40, 0),
        line(20, 30, 40, 0),
        line(20, 30, 0, 0),
      ]);
      final r = f.at(20, 10)!;
      expect(r.outer, hasLength(3));
      expect(r.area, closeTo(600, 1e-9));
      expect(r.holes, isEmpty);
      expect(f.entitiesOf(r), {0, 1, 2});
      expect(f.at(0, 20), isNull);
      expect(f.at(-5, -5), isNull);
      expect(finder([]).at(0, 0), isNull);
    });

    test('lines that cross and run on', () {
      final f = finder([
        line(-10, 0, 50, 0),
        line(-10, 20, 50, 20),
        line(0, -10, 0, 30),
        line(30, -10, 30, 30),
        // A loose line inside, and one that hangs off a side.
        line(5, 5, 10, 8),
        line(20, 0, 20, 10),
      ]);
      final r = f.at(15, 12)!;
      expect(r.area, closeTo(600, 1e-9));
      expect(r.outer, hasLength(4));
      expect(r.holes, isEmpty);
    });

    test('part of a room when a line divides it', () {
      final f = finder([rect(0, 0, 30, 20), line(10, -5, 10, 25)]);
      expect(f.at(5, 5)!.area, closeTo(200, 1e-9));
      expect(f.at(20, 5)!.area, closeTo(400, 1e-9));
    });

    test('arcs, which stay arcs', () {
      final f = finder([
        line(0, 0, 0, 10),
        line(20, 0, 20, 10),
        line(0, 0, 20, 0),
        CadArc(
          _p,
          center: const CadVec3(10, 10),
          radius: 10,
          startAngle: 0,
          endAngle: math.pi,
        ),
      ]);
      final r = f.at(10, 5)!;
      expect(r.area, closeTo(200 + math.pi * 50, 1e-9));
      expect(r.outer.where((v) => v.bulge != 0).single.bulge, closeTo(1, 1e-9));
      expect(r.contains(10, 19), isTrue);
      expect(r.contains(1, 19), isFalse);
    });

    test('overlapping circles, in three parts', () {
      final f = finder([circle(0, 0, 10), circle(10, 0, 10)]);
      const lens = 122.8369698608757;
      expect(f.at(5, 0)!.area, closeTo(lens, 1e-6));
      expect(f.at(-5, 0)!.area, closeTo(math.pi * 100 - lens, 1e-6));
      expect(f.at(15, 0)!.area, closeTo(math.pi * 100 - lens, 1e-6));
    });

    test('ellipses, splines and solids', () {
      final ellipse = CadEllipse(
        _p,
        center: const CadVec3(0, 0),
        majorAxis: const CadVec3(20, 0),
        ratio: 0.5,
      );
      expect(finder([ellipse]).at(0, 0)!.area, closeTo(200 * math.pi, 0.1));
      final half = CadEllipse(
        _p,
        center: const CadVec3(0, 0),
        majorAxis: const CadVec3(20, 0),
        ratio: 0.5,
        endParam: math.pi,
      );
      expect(finder([half]).at(0, 5), isNull);
      expect(
        finder([half, line(-20, 0, 20, 0)]).at(0, 5)!.area,
        closeTo(100 * math.pi, 0.1),
      );
      const spline = CadSpline(
        _p,
        degree: 3,
        fitPoints: [CadVec3(0, 0), CadVec3(10, 8), CadVec3(20, 0)],
      );
      expect(finder([spline, line(0, 0, 20, 0)]).at(10, 4), isNotNull);
      const solid = CadSolid(
        _p,
        corners: [CadVec3(0, 0), CadVec3(9, 0), CadVec3(0, 9), CadVec3(9, 9)],
      );
      expect(finder([solid]).at(4, 4)!.area, closeTo(81, 1e-9));
    });

    test('a multiline with lines across its ends', () {
      const x = CadVec3(1, 0), y = CadVec3(0, 1);
      const params = [
        [1.0, 0.0],
        [-1.0, 0.0],
      ];
      const wall = CadMLine(
        _p,
        style: CadMLineStyle(
          'WALL',
          elements: [CadMLineElement(offset: 1), CadMLineElement(offset: -1)],
        ),
        vertices: [
          CadMLineVertex(CadVec3.zero, direction: x, miter: y, params: params),
          CadMLineVertex(CadVec3(9, 0), direction: x, miter: y, params: params),
        ],
      );
      final f = finder([wall, line(0, -1, 0, 1), line(9, -2, 9, 2)]);
      expect(explodeEntity(wall, CadDrawing()), hasLength(2));
      expect(f.at(5, 0)!.area, closeTo(18, 1e-9));
    });

    test('mirrored objects, which face down', () {
      const n = CadVec3(0, 0, -1);
      final f = finder([
        const CadPolyline(
          _p,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(0, 10),
            CadPolylineVertex(20, 10),
            CadPolylineVertex(20, 0),
          ],
          normal: n,
        ),
        const CadArc(
          _p,
          center: CadVec3(10, 0),
          radius: 10,
          startAngle: math.pi,
          endAngle: 2 * math.pi,
          normal: n,
        ),
        const CadCircle(_p, center: CadVec3(10, 5), radius: 2, normal: n),
      ]);
      final r = f.at(-3, 5)!;
      expect(r.area, closeTo(200 + 50 * math.pi - 4 * math.pi, 1e-6));
    });

    test('endless lines', () {
      final f = finder([
        rect(0, 0, 10, 10),
        const CadRay(
          _p,
          start: CadVec3(5, 100),
          direction: CadVec3(0, 1),
          bothWays: true,
        ),
        const CadRay(_p, start: CadVec3(7, 5), direction: CadVec3(1, 0)),
        const CadRay(_p, start: CadVec3(7, 5), direction: CadVec3(0, 0, 1)),
      ]);
      expect(f.at(2, 2)!.area, closeTo(50, 1e-6));
      expect(f.at(6, 2)!.area, closeTo(50, 1e-6));
      expect(
        finder([
          const CadRay(_p, start: CadVec3(7, 5), direction: CadVec3(1, 0)),
        ]).at(0, 0),
        isNull,
      );
    });

    test('what is in a block, but not a dimension', () {
      final blocks = [
        CadBlock(
          'B',
          entities: [
            rect(0, 0, 10, 10),
            const CadInsert(_p, block: 'B', position: CadVec3.zero),
          ],
        ),
        CadBlock('*D1', entities: [line(-50, 5, 50, 5)]),
      ];
      final f = finder([
        const CadInsert(_p, block: 'B', position: CadVec3(5, 5)),
        const CadInsert(_p, block: '*D1', position: CadVec3.zero),
        null,
      ], blocks: blocks);
      final r = f.at(10, 10)!;
      expect(r.area, closeTo(100, 1e-9));
      expect(f.entitiesOf(r), {0});
    });

    test('only the layers asked for', () {
      final es = [rect(0, 0, 10, 10), line(5, -1, 5, 11, 'OFF')];
      expect(finder(es).at(2, 2)!.area, closeTo(50, 1e-9));
      expect(
        finder(es, include: (l) => l != 'OFF').at(2, 2)!.area,
        closeTo(100, 1e-9),
      );
    });
  });

  group('holes', () {
    test('are the shapes inside, and not what is inside those', () {
      final f = finder([
        rect(0, 0, 100, 60),
        circle(20, 20, 5),
        circle(20, 20, 2),
        // Two that touch make one hole.
        rect(50, 10, 60, 20),
        rect(60, 10, 70, 20),
      ]);
      final r = f.at(5, 5)!;
      expect(r.holes, hasLength(2));
      expect(r.area, closeTo(6000 - 25 * math.pi - 200, 1e-6));
      expect(r.contains(20, 20), isFalse);
      expect(f.at(20, 20)!.area, closeTo(4 * math.pi, 1e-9));
      final (x, y) = r.interior;
      expect(r.contains(x, y), isTrue);
    });

    test('can hang from the boundary by a line', () {
      final f = finder([
        rect(0, 0, 40, 40),
        circle(20, 20, 5),
        line(0, 20, 15, 20),
      ]);
      // From several places, as the walk can start anywhere.
      for (final (x, y) in [(5.0, 30.0), (5.0, 10.0), (35.0, 20.0)]) {
        final r = f.at(x, y)!;
        expect(r.holes, hasLength(1));
        expect(r.area, closeTo(1600 - 25 * math.pi, 1e-6));
      }
    });

    test('hanging from it keep what is inside them', () {
      final f = finder([
        rect(0, 0, 40, 40),
        circle(20, 20, 9),
        line(0, 20, 11, 20),
        circle(20, 20, 3),
      ]);
      expect(f.at(5, 30)!.holes, hasLength(1));
      expect(f.at(20, 26)!.area, closeTo(72 * math.pi, 1e-6));
    });

    test('are left out of a room that shares its walls', () {
      final f = finder([
        rect(0, 0, 40, 40),
        rect(10, 0, 20, 10),
        rect(80, 80, 90, 90),
      ]);
      final r = f.at(30, 30)!;
      expect(r.area, closeTo(1500, 1e-9));
      expect(r.holes, isEmpty);
    });
  });

  test('lines drawn twice, and far from the origin', () {
    const o = 6250000.0;
    final f = finder([
      line(o, o, o + 40, o),
      line(o + 40, o, o, o),
      line(o + 10, o, o + 30, o),
      line(o + 40, o, o + 20, o + 30),
      line(o + 20, o + 30, o, o),
      circle(o + 20, o + 10, 3),
      circle(o + 20, o + 10, 3),
    ]);
    final r = f.at(o + 20, o + 5)!;
    expect(r.area, closeTo(600 - 9 * math.pi, 1e-3));
    expect(r.holes, hasLength(1));
  });

  test('a fillet and lines tangent to it', () {
    // The straight sides run on past where the arcs start.
    final f = finder([
      line(-5, 0, 40, 0),
      line(0, -5, 0, 40),
      line(40, 0, 40, 40),
      line(0, 40, 40, 40),
      CadArc(
        _p,
        center: const CadVec3(10, 10),
        radius: 10,
        startAngle: math.pi,
        endAngle: 1.5 * math.pi,
      ),
    ]);
    const corner = 100 - 25 * math.pi;
    expect(f.at(20, 20)!.area, closeTo(1600 - corner, 1e-6));
    expect(f.at(1, 1)!.area, closeTo(corner, 1e-6));
  });

  test('random lines and circles divide a square completely', () {
    for (var seed = 0; seed < 25; seed++) {
      final rnd = math.Random(seed);
      double r() => rnd.nextDouble() * 100;
      final f = finder([
        rect(0, 0, 100, 100),
        for (var i = 0; i < 25; i++) line(r(), r(), r(), r()),
        for (var i = 0; i < 12; i++)
          () {
            final x = 10 + r() * .8, y = 10 + r() * .8;
            return circle(x, y, 1 + rnd.nextDouble() * 9);
          }(),
      ]);
      final all = f.all();
      expect(all.fold(0.0, (a, r) => a + r.area), closeTo(10000, 1e-5));
      for (final a in all) {
        final (x, y) = a.interior;
        if (a.area > 1e-3) {
          expect(f.at(x, y)!.area, closeTo(a.area, 1e-7), reason: '$seed');
        }
      }
    }
  });

  group('selected shapes', () {
    double total(List<CadEntity> es) =>
        finder(es).filled().fold(0.0, (a, r) => a + r.area);

    test('are filled less the shapes inside, and so on', () {
      expect(
        total([
          circle(0, 0, 10),
          circle(0, 0, 5),
          circle(0, 0, 1),
          rect(50, 0, 60, 10),
        ]),
        closeTo(math.pi * (100 - 25 + 1) + 100, 1e-6),
      );
      expect(total([rect(0, 0, 9, 9), line(3, 0, 3, 9)]), closeTo(81, 1e-9));
      expect(total([line(3, 0, 3, 9)]), 0);
    });
  });

  group('gaps', () {
    test('between two ends', () {
      final f = finder([
        line(0, 0, 40, 0),
        line(40, 0, 40, 30),
        line(40, 30, 0, 30),
        line(0, 29, 0, 0),
      ]);
      expect(f.at(20, 10), isNull);
      final g = f.gapsAround(20, 10).single;
      expect(g.length, closeTo(1, 1e-9));
      expect(g.x0, 0);
      expect(f.gapsAround(200, 10), isEmpty);
    });

    test('where a line stops short of a side', () {
      final f = finder([
        rect(0, 0, 40, 30),
        rect(100, 0, 140, 30),
        line(40.5, 10, 99, 10),
        line(40, 20, 99.7, 20),
      ]);
      final gaps = f.gapsAround(70, 15);
      expect(
        [for (final g in gaps) g.length],
        [closeTo(1, 1e-9), closeTo(0.5, 1e-9), closeTo(0.3, 1e-9)],
      );
    });

    test('an open mouth, but not most of a shape', () {
      final u = [line(0, 0, 0, 30), line(0, 0, 20, 0), line(20, 0, 20, 30)];
      expect(finder(u).gapsAround(10, 10).single.length, closeTo(20, 1e-9));
      expect(finder(u.sublist(0, 2)).gapsAround(3, 3), isEmpty);
      expect(finder([circle(0, 0, 1)]).gapsAround(5, 5), isEmpty);
    });
  });
}
