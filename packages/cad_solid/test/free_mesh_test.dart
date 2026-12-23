import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

/// How far the middles of the triangles and of their sides are from the
/// faces they are on, at most.
double worst(Solid s, TriMesh m) {
  var out = 0.0;
  for (var t = 0; t < m.triangleCount; t++) {
    final [a, b, c] = [
      for (var k = 0; k < 3; k++) m.points[m.triangles[3 * t + k]],
    ];
    final surface = s.faces[m.faces[t]].surface;
    for (final p in [
      (a + b + c) * (1 / 3),
      (a + b) * 0.5,
      (b + c) * 0.5,
      (c + a) * 0.5,
    ]) {
      out = math.max(out, surface.distance(p).abs());
    }
  }
  return out;
}

Solid spring(double turns, {Loop? wire}) => SolidFeature(
  kind: SolidKind.sweep,
  sizes: const {},
  outline: wire ?? circleLoop(0, 0, 1),
  coil: Coil(radius: 10, height: 4 * turns, turns: turns),
).build();

void main() {
  test('a spring takes no more triangles than it needs', () {
    final s = spring(3);
    final m = meshSolid(s, tolerance: 0.05);
    expect(m.isClosed, isTrue);
    expect(worst(s, m), lessThan(0.055));
    // Steps of 10 degrees round the wire and along the coil.
    expect(m.triangleCount / 3, inInclusiveRange(2 * 36 * 36, 3 * 36 * 36));
    final length = 3 * math.sqrt(math.pow(20 * pi, 2) + 16);
    expect(m.volume, closeTo(pi * length, 0.01 * pi * length));
  });

  test('stays within its tolerance, whole or cut', () {
    final wire = [
      const CadPolylineVertex(-1, -1),
      const CadPolylineVertex(1, -1, bulge: 0.6),
      const CadPolylineVertex(1, 1),
      const CadPolylineVertex(-1, 0.5),
    ];
    final s = spring(1.3, wire: wire);
    final box = boxSolid(
      9,
      9,
      9,
      frame: frameAt(const CadVec3(3, 2, -3), const CadVec3(0.2, 0.1, 1)),
    );
    for (final t in [s, subtractSolids(s, box), intersectSolids(s, box)]) {
      for (final tolerance in [0.05, 0.003]) {
        final m = meshSolid(t, tolerance: tolerance);
        expect(m.isClosed, isTrue);
        expect(worst(t, m), lessThan(1.1 * tolerance));
      }
    }
  });

  group('steps along a curve', () {
    void expectWithin(BSpline c, double tolerance) {
      final at = [...c.steps(tolerance, 0.3), c.to];
      for (var i = 0; i + 1 < at.length; i++) {
        expect(at[i + 1], greaterThan(at[i]));
        final a = c.at(at[i]).$1, b = c.at(at[i + 1]).$1;
        for (var k = 1; k < 8; k++) {
          final p = c.at(at[i] + (at[i + 1] - at[i]) * k / 8).$1 - a;
          final d = b - a;
          expect(d.cross(p).length / d.length, lessThan(1.3 * tolerance));
        }
      }
    }

    test('are as many as it bends', () {
      final wave = BSpline(
        3,
        const [0, 0, 0, 0, 1, 2, 2, 2, 2],
        const [
          CadVec3(0, 0),
          CadVec3(5, 20),
          CadVec3(10, -20),
          CadVec3(15, 20),
          CadVec3(20, 0),
        ],
      );
      expectWithin(wave, 0.1);
      expectWithin(wave, 0.001);
      expect(
        wave.steps(0.001, 9).length,
        inInclusiveRange(
          8 * wave.steps(0.1, 9).length,
          12 * wave.steps(0.1, 9).length,
        ),
      );
    });

    test('meet its corners, and are few where it is straight', () {
      // Straight for 100, then round a corner.
      final c = BSpline(
        2,
        const [0, 0, 0, 1, 1, 2, 2, 2],
        const [
          CadVec3(0, 0),
          CadVec3(50, 0),
          CadVec3(100, 0),
          CadVec3(100, 10),
          CadVec3(90, 10),
        ],
      );
      final at = c.steps(0.01, 0.2);
      expect(at.where((t) => t > 0 && t < 1), hasLength(1));
      expect(at, contains(1));
      expect(at.last, greaterThan(1.5));
    });

    test('find a sharp bend between the places looked at', () {
      final c = BSpline(
        3,
        const [0, 0, 0, 0, 1, 1, 1, 1],
        const [
          CadVec3(0, 0),
          CadVec3(10, 10.001),
          CadVec3(0, 10),
          CadVec3(10, 0),
        ],
      );
      expectWithin(c, 0.001);
    });
  });
}
