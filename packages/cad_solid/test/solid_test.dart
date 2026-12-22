import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

/// Checks structure and mesh, and that the volume is [volume].
void sound(Solid s, double volume, {double? area}) {
  expect(s.problems(), isEmpty);
  final m = meshSolid(s, tolerance: 1e-3, angle: 0.05);
  expect(m.isClosed, isTrue);
  expect(m.volume, closeTo(volume, 2e-3 * volume.abs()));
  if (area != null) expect(m.area, closeTo(area, 2e-3 * area));
}

void main() {
  group('primitives', () {
    test('box', () => sound(boxSolid(2, 3, 4), 24, area: 52));
    test('wedge', () => sound(wedgeSolid(3, 2, 4), 12));
    test('cylinder', () => sound(cylinderSolid(2, 5), 20 * math.pi));
    test(
      'cone',
      () => sound(coneSolid(3, 4), 12 * math.pi, area: 24 * math.pi),
    );
    test(
      'upside down cone',
      () => sound(coneSolid(0, 4, topRadius: 3), 12 * math.pi),
    );
    test(
      'cut-off cone',
      () => sound(coneSolid(3, 4, topRadius: 1), 4 * math.pi / 3 * 13),
    );
    test(
      'sphere',
      () => sound(sphereSolid(3), 36 * math.pi, area: 36 * math.pi),
    );
    test(
      'torus',
      () => sound(
        torusSolid(5, 2),
        40 * math.pi * math.pi,
        area: 40 * math.pi * math.pi,
      ),
    );
  });

  final frame = frameAt(
    const CadVec3(100, -40, 7),
    const CadVec3(1, 2, 3),
    const CadVec3(0, 1, 0),
  );
  const v = CadPolylineVertex.new;

  group('extrude', () {
    // A slot with a straight notch and a bulge inwards.
    final slot = [
      v(0, 0),
      v(10, 0, bulge: 1),
      v(10, 4),
      v(6, 4, bulge: -0.5),
      v(2, 4),
      v(0, 4),
    ];
    final holes = [circleLoop(10, 2, 1), rectangleLoop(1, 1, 2, 1)];

    test('arcs, holes and any frame', () {
      final flat = loopArea(slot) - math.pi - 2;
      sound(extrude(slot, 3, holes: holes), flat * 3);
      final tilted = extrude(
        reverseLoop(slot),
        -3,
        holes: [for (final h in holes) reverseLoop(h)],
        frame: frame,
      );
      sound(tilted, flat * 3);
      expect(tilted.locate(frame.at(5, 2, -1)), Containment.inside);
      expect(tilted.locate(frame.at(5, 2, 1)), Containment.outside);
      expect(tilted.locate(frame.at(5, 2, 0)), Containment.boundary);
      expect(tilted.locate(frame.at(10, 2, -1)), Containment.outside);
      expect(tilted.locate(frame.at(11.5, 2, -1)), Containment.inside);
    });

    test('an arc over half a turn', () {
      final loop = [v(0, 0, bulge: 2), v(1, 0)];
      sound(extrude(loop, 2), loopArea(loop) * 2);
    });

    test('refuses bad outlines', () {
      final square = rectangleLoop(0, 0, 4, 4);
      void bad(String why, Solid Function() make) => expect(
        make,
        throwsA(
          isA<SolidException>().having((e) => '$e', 'message', contains(why)),
        ),
      );
      bad('height', () => extrude(square, 0));
      bad('no area', () => extrude([v(0, 0), v(1, 0), v(2, 0)], 1));
      bad('no area', () => extrude([v(0, 0)], 1));
      bad('no number', () => extrude([v(0, double.nan), v(1, 0)], 1));
      bad(
        'crosses itself',
        () => extrude([v(0, 0), v(4, 4), v(4, 0), v(0, 5)], 1),
      );
      bad(
        'outlines cross',
        () => extrude(square, 1, holes: [rectangleLoop(3, 3, 4, 4)]),
      );
      bad(
        'outside the outline',
        () => extrude(square, 1, holes: [rectangleLoop(6, 6, 1, 1)]),
      );
      bad(
        'inside another',
        () => extrude(
          square,
          1,
          holes: [rectangleLoop(1, 1, 2, 2), rectangleLoop(1.5, 1.5, 1, 1)],
        ),
      );
      bad('length', () => boxSolid(0, 1, 1));
      bad('radius', () => coneSolid(0, 1));
      bad('ring', () => torusSolid(1, 1));
    });
  });

  group('revolve', () {
    const up = CadVec3(0, 1);

    test('straight, slanted and curved sides with a hole', () {
      final loop = [
        v(2, 0),
        v(6, 0),
        v(6, 2, bulge: 0.4),
        v(5, 4),
        v(3, 4, bulge: -0.3),
        v(2, 3),
      ];
      final hole = circleLoop(4, 2, 0.5);
      // Pappus: area times the way of its centre, summed over thin strips.
      double moment(Loop l) {
        final f = flattenLoop(l, tolerance: 1e-7);
        var m = 0.0;
        for (var i = 0; i < f.length; i++) {
          final a = f[i], b = f[(i + 1) % f.length];
          m += (a.x + b.x) * (a.x * b.y - b.x * a.y) / 6;
        }
        return m.abs();
      }

      final m = moment(loop) - moment(hole);
      for (final angle in [2 * math.pi, 1.0, math.pi, 5.0, -1.0, -4.0]) {
        for (final flip in [false, true]) {
          sound(
            revolve(
              flip ? reverseLoop(loop) : loop,
              holes: [hole],
              axisFrom: flip ? up : CadVec3.zero,
              axisTo: flip ? CadVec3.zero : up,
              angle: angle,
              frame: frame,
            ),
            m * angle.abs(),
          );
        }
      }
    });

    test('turns right-handed about the axis', () {
      final s = revolve(
        rectangleLoop(1, 0, 1, 1),
        axisFrom: CadVec3.zero,
        axisTo: up,
        angle: 1,
      );
      expect(s.locate(const CadVec3(1.4, 0.5, -0.5)), Containment.inside);
      expect(s.locate(const CadVec3(1.4, 0.5, 0.5)), Containment.outside);
    });

    test('part turns that touch the axis', () {
      final half = [v(0, 0), v(3, 0), v(0, 4)];
      for (final angle in [1.0, 4.0]) {
        sound(
          revolve(half, axisFrom: up, axisTo: CadVec3.zero, angle: angle),
          6 * angle,
        );
      }
      final ball = [v(0, -2, bulge: 1), v(0, 2)];
      sound(
        revolve(ball, axisFrom: CadVec3.zero, axisTo: up, angle: 2),
        32 * math.pi / 3 / math.pi,
      );
    });

    test('refuses what it cannot turn', () {
      void bad(String why, Loop loop, {CadVec3 to = up, double angle = 1}) =>
          expect(
            () =>
                revolve(loop, axisFrom: CadVec3.zero, axisTo: to, angle: angle),
            throwsA(
              isA<SolidException>().having(
                (e) => e.message,
                'message',
                contains(why),
              ),
            ),
          );
      bad('crosses the axis', rectangleLoop(-1, 0, 2, 2));
      bad('crosses the axis', [v(0, 0, bulge: 1), v(0, 2, bulge: 0.5)]);
      bad('two different', rectangleLoop(1, 0, 2, 2), to: CadVec3.zero);
      bad('angle', rectangleLoop(1, 0, 2, 2), angle: 0);
      bad('reaches the axis', [v(1, 0, bulge: 0.1), v(1, 9)]);
    });
  });

  group('solids', () {
    test('move as a whole', () {
      final s = coneSolid(3, 4, topRadius: 1);
      final m = s.moved(frame);
      sound(m, 4 * math.pi / 3 * 13);
      expect(m.faces.length, s.faces.length);
      expect(m.edges.length, s.edges.length);
      expect(m.vertices.length, s.vertices.length);
      expect(m.locate(frame.at(0, 0, 3.9)), Containment.inside);
      expect(m.locate(frame.at(1.2, 0, 3.9)), Containment.outside);
      expect(Solid.empty.isEmpty, isTrue);
      expect(Solid.empty.bounds.diagonal, 0);
      sound(torusSolid(5, 1).moved(frame), 10 * math.pi * math.pi);
      sound(sphereSolid(5).moved(frame), 500 * math.pi / 3);
      sound(cylinderSolid(5, 1).moved(frame), 25 * math.pi);
    });

    test('tell inside from outside like their formulas do', () {
      final random = math.Random(4);
      double r() => random.nextDouble() * 14 - 7;
      final cases = <(Solid, double Function(CadVec3))>[
        (sphereSolid(4), (p) => p.length - 4),
        (
          torusSolid(4, 1.5),
          (p) => CadVec3(CadVec3(p.x, p.y).length - 4, p.z).length - 1.5,
        ),
        (
          coneSolid(5, 6),
          (p) => math.max(-p.z, CadVec3(p.x, p.y).length - 5 * (6 - p.z) / 6),
        ),
        (
          cylinderSolid(4, 5),
          (p) =>
              math.max(math.max(-p.z, p.z - 5), CadVec3(p.x, p.y).length - 4),
        ),
      ];
      for (final (s, f) in cases) {
        for (var i = 0; i < 300; i++) {
          final p = CadVec3(r(), r(), r());
          expect(
            s.locate(p),
            f(p) < 0 ? Containment.inside : Containment.outside,
          );
        }
      }
    });
  });

  test('charts lead back to where they came from', () {
    final surfaces = <Surface>[
      PlaneSurface(frame),
      CylinderSurface(frame, 3),
      ConeSurface(frame, 3, 0.4),
      ConeSurface(frame, 3, -0.4),
      ConeSurface(frame, 3, 1e-6),
      SphereSurface(frame, 3),
      TorusSurface(frame, 5, 2, 1),
    ];
    for (final s in surfaces) {
      for (final q in [
        const CadVec3(0.3, 0.4),
        const CadVec3(-1.5, 0.7),
        const CadVec3(2, -1.8),
      ]) {
        final p = s.fromChart(q);
        expect(s.distance(p).abs(), lessThan(1e-9));
        expect((s.toChart(p) - q).length, lessThan(1e-8));
        // Counter-clockwise from the normal's side.
        final a = s.fromChart(q + const CadVec3(1e-4, 0)) - p;
        final b = s.fromChart(q + const CadVec3(0, 1e-4)) - p;
        expect(a.cross(b).normalized().dot(s.normal(p)), closeTo(1, 1e-3));
        final off = p + s.normal(p) * 0.1;
        expect(s.distance(off), closeTo(0.1, 1e-9));
        expect((s.project(off) - p).length, lessThan(1e-9));
      }
    }
  });
}
