import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

Matcher near(CadVec3 v, [double eps = 1e-9]) => isA<CadVec3>()
    .having((p) => p.x, 'x', closeTo(v.x, eps))
    .having((p) => p.y, 'y', closeTo(v.y, eps))
    .having((p) => p.z, 'z', closeTo(v.z, eps));

void main() {
  group('splinePoints', () {
    test('fit points only become a Catmull-Rom curve', () {
      final pts = splinePoints(
        const CadSpline(
          CadEntityProps(),
          degree: 3,
          fitPoints: [CadVec3(0, 0), CadVec3(1, 1, 2), CadVec3(2, 0, 4)],
        ),
      );
      expect(pts, hasLength(1 + 2 * 12));
      expect(pts.first, near(CadVec3.zero));
      expect(pts[12], near(const CadVec3(1, 1, 2)));
      expect(pts.last, near(const CadVec3(2, 0, 4)));
    });

    test('two fit points are returned as is', () {
      const fit = [CadVec3(0, 0), CadVec3(1, 1)];
      expect(
        splinePoints(
          const CadSpline(CadEntityProps(), degree: 3, fitPoints: fit),
        ),
        fit,
      );
    });

    test('bad knot vectors fall back to the control polygon', () {
      const ctrl = [CadVec3(0, 0), CadVec3(1, 1), CadVec3(2, 0)];
      expect(
        splinePoints(
          const CadSpline(
            CadEntityProps(),
            degree: 2,
            controlPoints: ctrl,
            knots: [0, 1],
          ),
        ),
        ctrl,
      );
      expect(
        splinePoints(
          const CadSpline(
            CadEntityProps(),
            degree: 0,
            controlPoints: ctrl,
            knots: [0, 1, 2, 3],
          ),
        ),
        ctrl,
      );
    });

    test('rational quadratic quarter circle', () {
      final w = math.sqrt1_2;
      final pts = splinePoints(
        CadSpline(
          const CadEntityProps(),
          degree: 2,
          controlPoints: const [CadVec3(1, 0), CadVec3(1, 1), CadVec3(0, 1)],
          knots: const [0, 0, 0, 1, 1, 1],
          weights: [1, w, 1],
        ),
      );
      for (final p in pts) {
        expect(p.length, closeTo(1, 1e-9));
      }
    });

    test('uniform knots walk through several spans', () {
      final pts = splinePoints(
        const CadSpline(
          CadEntityProps(),
          degree: 1,
          controlPoints: [CadVec3(0, 0), CadVec3(1, 0), CadVec3(1, 1)],
          knots: [0, 0, 1, 2, 2],
        ),
      );
      expect(pts.first, near(CadVec3.zero));
      expect(pts.last, near(const CadVec3(1, 1)));
      expect(pts, contains(near(const CadVec3(1, 0))));
    });

    test('repeated interior knots do not divide by zero', () {
      final pts = splinePoints(
        const CadSpline(
          CadEntityProps(),
          degree: 2,
          controlPoints: [
            CadVec3(0, 0),
            CadVec3(1, 1),
            CadVec3(2, 0),
            CadVec3(3, 1),
          ],
          knots: [0, 0, 0, 1, 1, 1, 1],
        ),
      );
      expect(pts.every((p) => p.x.isFinite && p.y.isFinite), isTrue);
    });
  });
}
