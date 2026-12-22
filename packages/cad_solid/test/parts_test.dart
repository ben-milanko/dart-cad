import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const props = CadEntityProps();

double area(Loop outer, List<Loop> holes) {
  final pts = [...outer, for (final h in holes) ...h];
  final t = triangulate(outer, holes);
  var sum = 0.0;
  for (var i = 0; i < t.length; i += 3) {
    final a = pts[t[i]], b = pts[t[i + 1]], c = pts[t[i + 2]];
    final s = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
    expect(s, greaterThanOrEqualTo(-1e-9));
    sum += s / 2;
  }
  return sum;
}

void main() {
  group('outlines', () {
    test('from circles and closed polylines only', () {
      const circle = CadCircle(props, center: CadVec3(5, 5), radius: 2);
      expect(loopArea(loopFromEntity(circle)!), closeTo(4 * math.pi, 1e-9));
      const square = [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(2, 0),
        CadPolylineVertex(2, 2),
        CadPolylineVertex(0, 2),
      ];
      expect(
        loopFromEntity(
          const CadPolyline(props, vertices: square, closed: true),
        ),
        hasLength(4),
      );
      // Closed by its last point rather than its flag.
      expect(
        loopFromEntity(CadPolyline(props, vertices: [...square, square[0]])),
        hasLength(4),
      );
      for (final CadEntity e in [
        const CadPolyline(props, vertices: square),
        const CadPolyline(props, vertices: [], closed: true),
        const CadPolyline(
          props,
          vertices: [CadPolylineVertex(0, 0), CadPolylineVertex(1, 0)],
          closed: true,
        ),
        const CadPolyline(props, vertices: square, closed: true, is3d: true),
        const CadLine(props, start: CadVec3.zero, end: CadVec3(1, 0)),
      ]) {
        expect(loopFromEntity(e), isNull);
      }
    });

    test('area, reversing and flattening agree on arcs', () {
      final slot = [
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(10, 0, bulge: 1),
        const CadPolylineVertex(10, 4),
        const CadPolylineVertex(0, 4, bulge: -0.3),
      ];
      final a = loopArea(slot);
      expect(loopArea(reverseLoop(slot)), closeTo(-a, 1e-9));
      final flat = flattenLoop(slot, tolerance: 1e-5);
      expect(loopArea(flat), closeTo(a, 1e-3));
      expect(loopContains(flat, 11, 2), isTrue);
      expect(loopContains(flat, 0.1, 2), isFalse);
      expect(loopsCross(flat), isFalse);
      expect(loopsCross(flat, rectangleLoop(5, 1, 20, 1)), isTrue);
      expect(loopsCross(flat, rectangleLoop(5, 1, 2, 1)), isFalse);
    });
  });

  group('triangulate', () {
    test('concave outlines with many holes', () {
      final outer = [
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(100, 0),
        const CadPolylineVertex(100, 60),
        const CadPolylineVertex(60, 20),
        const CadPolylineVertex(50, 60),
        const CadPolylineVertex(0, 60),
      ];
      final holes = [
        for (var x = 5; x < 48; x += 8)
          for (var y = 5; y < 58; y += 8)
            reverseLoop(flattenLoop(circleLoop(x.toDouble(), y.toDouble(), 3))),
        reverseLoop(rectangleLoop(70, 5, 20, 10)),
      ];
      final expected = holes.fold(
        loopArea(outer),
        (sum, h) => sum + loopArea(h),
      );
      expect(area(outer, holes), closeTo(expected, 1e-6));
      final n = outer.length + holes.fold(0, (n, h) => n + h.length);
      expect(
        triangulate(outer, holes),
        hasLength(3 * (n + 2 * holes.length - 2)),
      );
    });

    test('random star outlines', () {
      final random = math.Random(7);
      for (var k = 0; k < 200; k++) {
        final n = 5 + random.nextInt(30);
        final outer = [
          for (var i = 0; i < n; i++)
            () {
              final r = 5 + random.nextDouble() * 20;
              final a = 2 * math.pi * i / n;
              return CadPolylineVertex(r * math.cos(a), r * math.sin(a));
            }(),
        ];
        final hole = reverseLoop(flattenLoop(circleLoop(0, 0, 1)));
        expect(
          area(outer, [hole]),
          closeTo(loopArea(outer) + loopArea(hole), 1e-6),
        );
      }
    });

    test('points in a line and crossing outlines still end', () {
      expect(
        area(const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(1, 0),
          CadPolylineVertex(2, 0),
          CadPolylineVertex(3, 0),
          CadPolylineVertex(3, 1),
        ], []),
        closeTo(1.5, 1e-9),
      );
      expect(
        triangulate(const [
          CadPolylineVertex(0, 0),
          CadPolylineVertex(1, 0),
          CadPolylineVertex(2, 0),
          CadPolylineVertex(3, 0),
        ]),
        hasLength(6),
      );
      // A hole outside its outline.
      expect(
        triangulate(rectangleLoop(0, 0, 1, 1), [
          reverseLoop(rectangleLoop(5, 5, 1, 1)),
        ]),
        isNotEmpty,
      );
    });
  });

  group('mesh', () {
    final box = SheetMetalPart(
      outline: rectangleLoop(0, 0, 10, 20),
      thickness: 5,
    ).mesh();

    test('measures a box', () {
      expect(box.points, hasLength(8));
      expect(box.volume, closeTo(1000, 1e-9));
      expect(box.area, closeTo(2 * (200 + 50 + 100), 1e-9));
      expect(box.creases(), hasLength(12));
      // A cone has its round edge only, with nothing drawn at the tip.
      final cone = meshSolid(coneSolid(20, 40), tolerance: 0.02);
      for (final (a, b) in cone.creases()) {
        expect(cone.points[a].z, 0);
        expect(cone.points[b].z, 0);
      }
      expect(box.faces.toSet(), hasLength(3));
    });

    test('knows when it is open or empty', () {
      final open = TriMesh(
        box.points,
        box.triangles.sublist(3),
        box.faces.sublist(1),
      );
      expect(open.isClosed, isFalse);
      final none = MeshBuilder().build();
      expect(none.isClosed, isFalse);
      expect(none.bounds, (CadVec3.zero, CadVec3.zero));
    });

    test('merges points across cell borders and skips slivers', () {
      final b = MeshBuilder(weld: 0.01);
      expect(b.point(const CadVec3(0.0199, 0, 0)), 0);
      expect(b.point(const CadVec3(0.0201, 0, 0)), 0);
      expect(b.point(const CadVec3(-0.001, 0, 0)), 1);
      expect(b.point(const CadVec3(0.001, 0, 0)), 1);
      b.triangle(
        CadVec3.zero,
        const CadVec3(0.001, 0, 0),
        const CadVec3(1, 0, 0),
      );
      expect(b.build().triangleCount, 0);
    });

    test('as STL', () {
      final bytes = encodeStl(box, scale: 25.4);
      final data = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.take(5)), isNot('solid'));
      expect(data.getUint32(80, Endian.little), 12);
      expect(bytes, hasLength(84 + 12 * 50));
      // The first triangle is on top: normal +Z, then a corner at Z 5.
      expect(data.getFloat32(84 + 8, Endian.little), 1);
      expect(data.getFloat32(84 + 20, Endian.little), closeTo(127, 1e-4));
    });
  });

  group('bend rules', () {
    double flat(BendRule rule, {double angle = math.pi / 2, double r = 3}) =>
        rule.allowance(angle: angle, radius: r, thickness: 2);

    test('K-factor and DIN 6935', () {
      expect(flat(const KFactorRule(0.5)), closeTo(math.pi / 2 * 4, 1e-9));
      const din = Din6935Rule();
      final k = 0.65 + 0.5 * math.log(1.5) / math.ln10;
      expect(flat(din), closeTo(math.pi / 2 * (3 + k), 1e-9));
      expect(flat(din, r: 20), closeTo(math.pi / 2 * 21, 1e-9));
      expect(flat(din, r: 0.01), closeTo(math.pi / 2 * 0.01, 1e-9));
    });

    test('a bend table interpolates and falls back', () {
      const table = BendTableRule([
        BendTableRow(thickness: 2, radius: 3, angle: math.pi / 2, deduction: 4),
        BendTableRow(thickness: 2, radius: 3, angle: math.pi / 4, deduction: 1),
      ]);
      expect(flat(table), closeTo(10 - 4, 1e-9));
      const mid = math.pi * 3 / 8;
      expect(
        flat(table, angle: mid),
        closeTo(2 * 5 * math.tan(mid / 2) - 2.5, 1e-9),
      );
      for (final (angle, r) in [
        (math.pi / 8, 3.0),
        (2.0, 3.0),
        (math.pi / 2, 5.0),
        (math.pi, 3.0),
      ]) {
        expect(
          flat(table, angle: angle, r: r),
          flat(const KFactorRule(), angle: angle, r: r),
        );
      }
    });
  });

  test('a flat pattern survives a DXF round trip', () {
    final flat = SheetMetalPart(
      outline: rectangleLoop(0, 0, 100, 60),
      thickness: 2,
      holes: [circleLoop(50, 30, 10)],
      flanges: [
        const SheetFlange(edge: 1, length: 30),
        const SheetFlange(edge: 3, length: 30, down: true),
      ],
    ).flatPattern();
    final back = readDxf(encodeDxf(flat.toDrawing()));
    expect(back.units, CadUnits.millimeters);
    final outline = loopFromEntity(back.modelSpace.first)!;
    expect(loopArea(outline), closeTo(loopArea(flat.outline), 1e-6));
    final hole = loopFromEntity(back.modelSpace[1])!;
    expect(loopArea(hole).abs(), closeTo(100 * math.pi, 1e-6));
    expect(back.layer('BEND_UP')!.linetype.toUpperCase(), 'DASHED');
    expect(back.modelSpace.map((e) => e.props.layer), [
      'OUTLINE',
      'HOLES',
      'BEND_UP',
      'BEND_DOWN',
    ]);
  });
}
