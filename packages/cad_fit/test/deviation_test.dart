import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_fit/cad_fit.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

Float64List cornersOf(TriMesh m) => Float64List.fromList([
  for (var i = 0; i < m.triangleCount; i++)
    for (final p in [m.triangle(i).$1, m.triangle(i).$2, m.triangle(i).$3]) ...[
      p.x,
      p.y,
      p.z,
    ],
]);

void main() {
  final plate = SheetMetalPart(
    outline: rectangleLoop(0, 0, 100, 50),
    thickness: 2,
    radius: 2,
    rule: const KFactorRule(0.4),
  ).mesh();

  test('distances are positive outside and negative inside', () {
    final d = deviationOf(
      Float32List.fromList([
        50, 25, 2.5, // over it
        50, 25, 1.7, // in it, near the top
        50, 25, -1, // under it
        -0.5, 25, 1, // beside it
        103, 54, 1, // off a corner
        50, 25, 20, // too far away
        500, 25, 1,
      ]),
      cornersOf(plate),
      limit: 6,
    );
    expect(d.distances[0], closeTo(0.5, 1e-5));
    expect(d.distances[1], closeTo(-0.3, 1e-5));
    expect(d.distances[2], closeTo(1, 1e-5));
    expect(d.distances[3], closeTo(0.5, 1e-5));
    expect(d.distances[4], closeTo(5, 1e-5));
    expect(d.distances[5], double.infinity);
    expect(d.distances[6], double.infinity);
    expect(d.beyond, closeTo(2 / 7, 1e-9));
    expect(d.within(0), closeTo(0.3, 1e-5));
    expect(d.within(1), closeTo(5, 1e-5));
  });

  test('every place is as far as it is from the nearest triangle', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 40, 30),
      thickness: 2,
      radius: 3,
      rule: const KFactorRule(0.4),
      holes: [circleLoop(15, 15, 5)],
      flanges: const [SheetFlange(edge: 1, length: 20)],
    );
    final all = cornersOf(part.mesh());
    final grid = TriangleGrid(all, 4);
    final far = TriangleGrid(all, 1000);
    final random = math.Random(1);
    final p = Float32List.fromList([
      for (var i = 0; i < 300; i++) ...[
        random.nextDouble() * 50 - 3,
        random.nextDouble() * 36 - 3,
        random.nextDouble() * 26 - 3,
      ],
    ]);
    final a = grid.distances(p), b = far.distances(p);
    for (var i = 0; i < a.length; i++) {
      if (b[i].abs() < 4) {
        expect(a[i], closeTo(b[i], 1e-4));
      } else {
        expect(a[i], double.infinity);
      }
    }
  });

  test('nothing is near no triangles', () {
    final d = deviationOf(Float32List(3), Float64List(0), limit: 1);
    expect(d.within(0.5), double.infinity);
    expect(d.beyond, 1);
    expect(ScanDeviation(Float32List(0), 1).beyond, 0);
  });
}
