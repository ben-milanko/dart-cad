import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// A box with lips, one side bent down, with holes.
SheetMetalPart _tray({bool unbent = false}) => SheetMetalPart(
  outline: rectangleLoop(0, 0, 200, 120),
  thickness: 2,
  radius: 3,
  holes: [circleLoop(60, 60, 10), rectangleLoop(100, 40, 30, 20)],
  flanges: [
    for (var i = 0; i < 4; i++)
      SheetFlange(
        edge: i,
        length: 40,
        angle: i == 2 ? math.pi / 3 : math.pi / 2,
        down: i == 3,
        unbent: unbent && i == 1,
        startInset: 8,
        endInset: 8,
        holes: [circleLoop(30, 20, 5)],
        flanges: [
          if (i == 0)
            const SheetFlange(edge: 2, length: 15, angle: 2.5, startInset: 20),
        ],
      ),
  ],
);

SheetMetalPart _cut() => _tray().copyWith(
  cuts: [
    SheetCut(
      SolidFeature(
        kind: SolidKind.box,
        sizes: const {
          SolidSize.length: 12,
          SolidSize.width: 40,
          SolidSize.height: 100,
        },
        position: const CadVec3(80, -20, -50),
      ),
    ),
  ],
);

void main() {
  for (final (name, part) in [
    ('a tray', _tray()),
    ('one with a side left flat', _tray(unbent: true)),
    ('one with a cut through a bend', _cut()),
    (
      'a stamp',
      SheetMetalPart(
        outline: rectangleLoop(0, 0, 100, 100),
        thickness: 1,
        forms: [SheetStamp(outline: circleLoop(50, 50, 20), depth: 5)],
        flanges: const [SheetFlange(edge: 0, length: 20, angle: math.pi / 2)],
      ),
    ),
  ]) {
    test('$name folds as its mesh does', () {
      final folding = part.folding();
      expect(part.folding(), same(folding));
      for (final fold in [0.0, 0.05, 0.4, 0.9, 1.0]) {
        final own = part.mesh(fold: fold), quick = folding.mesh(fold);
        expect(quick.isClosed, isTrue, reason: '$fold');
        expect(quick.volume, closeTo(own.volume, 1e-6 * own.volume));
        expect(quick.area, closeTo(own.area, 1e-6 * own.area));
        for (final (a, b) in [
          (quick.bounds.$1, own.bounds.$1),
          (quick.bounds.$2, own.bounds.$2),
        ]) {
          expect((a - b).length, lessThan(1e-6), reason: '$fold');
        }
        // As many edges, but for the ends of flat bends, which it divides.
        double drawn(TriMesh m, Iterable<(int, int)> edges) => edges.fold(
          0,
          (sum, e) => sum + (m.points[e.$1] - m.points[e.$2]).length,
        );
        final pairs = [
          for (var i = 0; i < folding.edges.length; i += 2)
            (folding.edges[i], folding.edges[i + 1]),
        ];
        final length = drawn(own, own.creases());
        expect(drawn(quick, pairs), closeTo(length, 1e-6 * length));

        // Every corner faces nearly the way its triangle does.
        final (points: _, :normals) = folding.at(fold);
        for (var i = 0; i < folding.triangles.length; i++) {
          final n = folding.normalOf[i] * 3;
          final d = CadVec3(normals[n], normals[n + 1], normals[n + 2]);
          expect(d.length, closeTo(1, 1e-9));
          expect(d.dot(quick.normals[i ~/ 3]), greaterThan(0.85));
        }
      }
    });
  }
}
