import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

Matcher near(CadVec3 v, [double eps = 1e-9]) => isA<CadVec3>()
    .having((p) => p.x, 'x', closeTo(v.x, eps))
    .having((p) => p.y, 'y', closeTo(v.y, eps))
    .having((p) => p.z, 'z', closeTo(v.z, eps));

void main() {
  group('splinePoints', () {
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

  group('fit points', () {
    const fit = [CadVec3(0, 0), CadVec3(3, 8), CadVec3(12, 1), CadVec3(20, 8)];

    CadSpline through(
      List<CadVec3> pts, {
      CadVec3? start,
      CadVec3? end,
      CadSplineSpacing spacing = CadSplineSpacing.chord,
      bool closed = false,
    }) => CadSpline(
      const CadEntityProps(),
      degree: 3,
      fitPoints: pts,
      startTangent: start,
      endTangent: end,
      spacing: spacing,
      closed: closed,
    );

    /// The distance from [p] to the polyline [line].
    double distance(CadVec3 p, List<CadVec3> line) {
      var best = double.infinity;
      for (var i = 1; i < line.length; i++) {
        final d = line[i] - line[i - 1];
        final l2 = d.dot(d);
        final t = l2 == 0 ? 0.0 : ((p - line[i - 1]).dot(d) / l2).clamp(0, 1);
        best = math.min(best, (p - line[i - 1] - d * t.toDouble()).length);
      }
      return best;
    }

    /// The curve drawn from the fit points is the one its control points
    /// give, up to the chords both are drawn with.
    void sameCurve(CadSpline s) {
      final drawn = splinePoints(s);
      final again = splinePoints(splineThroughFitPoints(s)!);
      for (final p in s.fitPoints) {
        expect(drawn, contains(near(p)));
        expect(distance(p, again), lessThan(0.1));
      }
      for (final p in again) {
        expect(distance(p, drawn), lessThan(0.1));
      }
    }

    // The expected control points are those ezdxf's fit_points_to_cad_cv
    // gives, which follows what CAD programs draw.
    test('without tangents the ends have no curvature', () {
      final s = splineThroughFitPoints(through(fit))!;
      expect(s.degree, 3);
      expect(s.knots, hasLength(10));
      expect(s.knots[4] / s.knots.last, closeTo(0.27943585245026953, 1e-12));
      expect(s.fitPoints, fit);
      const expected = [
        CadVec3(0, 0),
        CadVec3(0.7050689887576997, 3.9047146369847185),
        CadVec3(2.3510344915432655, 13.020170986898567),
        CadVec3(12.26599582832179, -4.03511805454568),
        CadVec3(17.482901335323632, 4.083066557520884),
        CadVec3(20, 8),
      ];
      expect(s.controlPoints, [for (final p in expected) near(p)]);
    });

    test('tangents only give directions', () {
      final s = splineThroughFitPoints(
        through(fit, start: const CadVec3(5, 0), end: const CadVec3(0, -2)),
      )!;
      const expected = [
        CadVec3(0, 0),
        CadVec3(2.848001248439177, 0),
        CadVec3(1.2751043730729013, 16.301637228232412),
        CadVec3(11.391421770192398, -8.55014231168786),
        CadVec3(20, 11.543381937578218),
        CadVec3(20, 8),
      ];
      expect(s.controlPoints, [for (final p in expected) near(p)]);
      expect(s.startTangent, const CadVec3(5, 0));
      expect(s.endTangent, const CadVec3(0, -2));
    });

    test('is drawn the way its control points are', () {
      sameCurve(through(fit));
      sameCurve(through(const [CadVec3(0, 0), CadVec3(1, 1, 2)]));
      sameCurve(through(fit, start: const CadVec3(1, 0)));
      sameCurve(through(fit, closed: true));
      for (final spacing in CadSplineSpacing.values) {
        sameCurve(through(fit, spacing: spacing, end: const CadVec3(1, 0)));
      }
      sameCurve(
        through([
          for (var i = 0; i < 300; i++)
            CadVec3(i * 1.5, ((i * 7919) % 13) - 6.0, (i % 5).toDouble()),
        ]),
      );
    });

    test('spacing changes the curve', () {
      final knots = [
        for (final spacing in CadSplineSpacing.values)
          splineThroughFitPoints(
            through(const [
              CadVec3(0, 0),
              CadVec3(4, 0),
              CadVec3(4, 9),
            ], spacing: spacing),
          )!.knots,
      ];
      expect(knots, [
        [0, 0, 0, 0, 4, 13, 13, 13, 13],
        [0, 0, 0, 0, 2, 5, 5, 5, 5],
        [0, 0, 0, 0, 1, 2, 2, 2, 2],
      ]);
    });

    test('a closed curve is smooth through its start', () {
      final circle = [
        for (var i = 0; i < 8; i++)
          CadVec3(math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)),
      ];
      // With and without the start repeated at the end.
      for (final pts in [
        circle,
        [...circle, circle.first],
      ]) {
        final s = through(pts, closed: true);
        final drawn = splinePoints(s);
        expect(drawn.first, near(drawn.last));
        for (final p in drawn) {
          expect(p.length, closeTo(1, 2e-3));
        }
        final c = splineThroughFitPoints(s)!.controlPoints;
        expect((c[1] - c[0]).x, closeTo(0, 1e-9));
        expect(c[1] - c[0], near(c.last - c[c.length - 2]));
      }
      // Tangents turn the start into an end again.
      final s = splineThroughFitPoints(
        through(circle, closed: true, start: const CadVec3(1, 0)),
      )!;
      expect(s.controlPoints[1].y, closeTo(0, 1e-9));
      expect(s.controlPoints.last, near(circle.first));
    });

    test('repeated points are passed once', () {
      final doubled = [
        for (final p in fit) ...[p, p],
      ];
      expect(
        splineThroughFitPoints(through(doubled))!.controlPoints,
        splineThroughFitPoints(through(fit))!.controlPoints,
      );
      const same = [CadVec3(1, 1), CadVec3(1, 1)];
      expect(splineThroughFitPoints(through(same)), isNull);
      expect(splinePoints(through(same)), same);
    });
  });
}
