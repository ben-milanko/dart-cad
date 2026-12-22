import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

double volumeOf(Solid s) {
  expect(s.problems(), isEmpty);
  final mesh = meshSolid(s, tolerance: 1e-4 * s.bounds.diagonal, angle: 0.05);
  expect(mesh.isClosed, isTrue);
  return mesh.volume;
}

CadPolylineVertex v(double x, double y, [double bulge = 0]) =>
    CadPolylineVertex(x, y, bulge: bulge);

Matcher refuses(String words) =>
    throwsA(isA<SolidException>().having((e) => e.message, 'message', words));

const closes =
    'With that taper, the outline or a hole closes up before the '
    'far end.';

void main() {
  test('a square becomes part of a pyramid', () {
    // In by 1 over a height of 5.
    final taper = math.atan(1 / 5);
    final s = extrude(rectangleLoop(0, 0, 10, 10), 5, taper: taper);
    expect(volumeOf(s), closeTo(5 / 3 * (100 + 64 + 80), 1e-9));
    expect(s.locate(const CadVec3(1, 1, 5)), Containment.boundary);
    expect(s.locate(const CadVec3(0.9, 5, 5)), Containment.outside);
    final out = extrude(rectangleLoop(0, 0, 10, 10), 5, taper: -taper);
    expect(volumeOf(out), closeTo(5 / 3 * (100 + 144 + 120), 1e-9));
  });

  test('down is the same upside down', () {
    final outline = [
      v(0, 0),
      v(12, 0, 0.4),
      v(12, 5),
      v(5, 5),
      v(5, 12),
      v(0, 12),
    ];
    final up = extrude(outline, 4, taper: 0.1);
    final down = extrude(outline, -4, taper: 0.1);
    expect(volumeOf(down), closeTo(volumeOf(up), 1e-6));
    expect(down.vertices.map((v) => v.point.z).toSet(), {-4.0, 0.0});
    for (final z in [0.5, 2.0, 3.5]) {
      for (final p in [(0.1, 0.1), (13.0, 2.0), (4.9, 6.0), (6.0, 4.8)]) {
        expect(
          down.locate(CadVec3(p.$1, p.$2, -z)),
          up.locate(CadVec3(p.$1, p.$2, z)),
        );
      }
    }
  });

  test('a circle becomes part of a cone, and holes widen', () {
    final taper = math.atan(1 / 5);
    final s = extrude(circleLoop(0, 0, 4), 5, taper: taper);
    expect(volumeOf(s), closeTo(math.pi * 5 / 3 * (16 + 9 + 12), 0.1));
    expect(s.faces.map((f) => f.surface).whereType<ConeSurface>().length, 2);
    final ring = extrude(
      circleLoop(0, 0, 4),
      5,
      holes: [circleLoop(0, 0, 1)],
      taper: taper,
    );
    expect(
      volumeOf(ring),
      closeTo(math.pi * 5 / 3 * (16 + 9 + 12 - 1 - 4 - 2), 0.1),
    );
  });

  // Volumes from drafting the straight solid in another modeller.
  group('arcs', () {
    test('that run on smoothly', () {
      final slot = [v(0, 0), v(10, 0, 1), v(10, 6), v(0, 6, 1)];
      final holes = [circleLoop(3, 3, 0.5), rectangleLoop(6, 2, 2, 2)];
      final s = extrude(slot, 5, holes: holes, taper: 0.1);
      expect(volumeOf(s), closeTo(353.0688, 0.1));
    });

    test('that meet sides at an angle', () {
      final dee = [v(0, 0), v(10, 0, 1)];
      expect(volumeOf(extrude(dee, 5, taper: 0.1)), closeTo(165.6163, 0.1));
      expect(volumeOf(extrude(dee, 5, taper: 0.4)), closeTo(88.3481, 0.1));
      // Now longer than half a turn, so it is in two halves.
      final wide = extrude(dee, 5, taper: -0.1);
      expect(volumeOf(wide), closeTo(230.0801, 0.1));
      expect(wide.faces, hasLength(5));
      final bite = [
        v(0, 0),
        v(12, 0),
        v(12, 10),
        v(8, 10, -1),
        v(4, 10),
        v(0, 10),
      ];
      expect(volumeOf(extrude(bite, 5, taper: 0.4)), closeTo(355.8577, 0.1));
    });

    test('that meet other arcs', () {
      final lens = [v(0, 0, 0.5), v(10, 0, 0.7)];
      expect(volumeOf(extrude(lens, 5, taper: 0.1)), closeTo(185.2870, 0.1));
      final moon = [v(0, 0, 1), v(10, 0, -0.5)];
      expect(volumeOf(extrude(moon, 5, taper: -0.1)), closeTo(145.9665, 0.1));
    });
  });

  test('can be combined and exported', () {
    final boss = extrude(
      [v(0, 0), v(10, 0, 1)],
      5,
      taper: 0.1,
      frame: frameAt(const CadVec3(5, 8, 3), CadVec3.unitZ),
    );
    final plate = boxSolid(20, 16, 4);
    final both = uniteSolids(plate, boss);
    final common = intersectSolids(plate, boss);
    expect(
      volumeOf(both),
      closeTo(volumeOf(plate) + volumeOf(boss) - volumeOf(common), 0.2),
    );
    expect(encodeStep([(name: 'boss', solid: both)]), contains('B_SPLINE'));
  });

  test('refuses what closes up', () {
    void bad(Loop l, double taper, {List<Loop> holes = const []}) => expect(
      () => extrude(l, 5, taper: taper, holes: holes),
      refuses(closes),
    );
    bad(rectangleLoop(0, 0, 10, 2), 0.3);
    bad(circleLoop(0, 0, 1), 0.3);
    bad(circleLoop(0, 0, 1), 0.7);
    bad(rectangleLoop(0, 0, 10, 10), -0.3, holes: [circleLoop(5, 5, 1)]);
    bad(rectangleLoop(0, 0, 10, 10), 0.3, holes: [circleLoop(5, 5, 4)]);
    bad([v(0, 0, 1), v(10, 0, -0.5)], 0.4);
    bad([v(0, 0, 0.3), v(10, 0, 0.3)], 0.4);
    bad([v(0, 0, 0.1), v(10, 0)], 0.4);
    expect(
      () => extrude(rectangleLoop(0, 0, 9, 9), 1, taper: math.pi / 2),
      refuses('The taper must be less than a right angle.'),
    );
  });
}
