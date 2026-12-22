import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_graphics/src/tessellate.dart'
    show arcSegments, ellipsePoints;
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

Matcher near(CadVec3 v, [double eps = 1e-9]) => isA<CadVec3>()
    .having((p) => p.x, 'x', closeTo(v.x, eps))
    .having((p) => p.y, 'y', closeTo(v.y, eps))
    .having((p) => p.z, 'z', closeTo(v.z, eps));

void main() {
  group('arcPoints', () {
    test('quarter arc from 0 to pi/2', () {
      final pts = arcPoints(const CadVec3(1, 1, 3), 2, 0, math.pi / 2);
      expect(pts.first, near(const CadVec3(3, 1, 3)));
      expect(pts.last, near(const CadVec3(1, 3, 3)));
      for (final p in pts) {
        expect((p - const CadVec3(1, 1, 3)).length, closeTo(2, 1e-9));
      }
    });

    test('end before start wraps counter-clockwise', () {
      final pts = arcPoints(CadVec3.zero, 1, math.pi, -math.pi / 2);
      // pi -> 3pi/2: a quarter turn through the third quadrant.
      expect(pts.first, near(const CadVec3(-1, 0)));
      expect(pts.last, near(const CadVec3(0, -1)));
      expect(pts.every((p) => p.x <= 1e-9 && p.y <= 1e-9), isTrue);
    });

    test('equal angles are a full circle, sweeps past 2pi clamp', () {
      final full = arcPoints(CadVec3.zero, 1, 0, 0);
      expect(full, hasLength(73));
      expect(full.last, near(full.first));
      final over = arcPoints(CadVec3.zero, 1, 0, 10 * math.pi);
      expect(over, hasLength(73));
    });

    test('angles from a damaged file end', () {
      expect(arcPoints(CadVec3.zero, 1, 1e300, 0), isNotEmpty);
      expect(arcPoints(CadVec3.zero, 1, double.nan, 0), hasLength(73));
      expect(
        ellipsePoints(
          CadVec3.zero,
          const CadVec3(1, 0),
          0.5,
          double.infinity,
          0,
          CadVec3.unitZ,
        ),
        hasLength(73),
      );
    });

    test('arcSegments clamps', () {
      expect(arcSegments(0), 2);
      expect(arcSegments(2 * math.pi), 72);
      expect(arcSegments(1000), 720);
    });
  });

  group('ellipsePoints', () {
    test('full ellipse lies on its axes', () {
      final pts = ellipsePoints(
        const CadVec3(10, 0),
        const CadVec3(4, 0),
        0.5,
        0,
        2 * math.pi,
        CadVec3.unitZ,
      );
      expect(pts.first, near(const CadVec3(14, 0)));
      expect(pts[18], near(const CadVec3(10, 2)));
      expect(pts.last, near(pts.first));
    });

    test('negative sweep wraps, oversized sweep clamps', () {
      final pts = ellipsePoints(
        CadVec3.zero,
        const CadVec3(2, 0),
        1,
        math.pi / 2,
        0,
        CadVec3.unitZ,
      );
      // pi/2 -> 2pi: three quarters.
      expect(pts.first, near(const CadVec3(0, 2)));
      expect(pts.last, near(const CadVec3(2, 0)));
      final over = ellipsePoints(
        CadVec3.zero,
        const CadVec3(2, 0),
        1,
        0,
        7,
        CadVec3.unitZ,
      );
      expect(over, hasLength(73));
    });

    test('a -Z normal flips the minor axis', () {
      final pts = ellipsePoints(
        CadVec3.zero,
        const CadVec3(1, 0),
        1,
        0,
        math.pi / 2,
        const CadVec3(0, 0, -1),
      );
      expect(pts.last, near(const CadVec3(0, -1)));
    });
  });

  group('bulgeSegment', () {
    test('zero bulge and zero-length chord give the end point', () {
      expect(bulgeSegment(CadVec3.zero, const CadVec3(1, 0), 0), [
        const CadVec3(1, 0),
      ]);
      expect(bulgeSegment(CadVec3.zero, CadVec3.zero, 1), [CadVec3.zero]);
    });

    test('negative bulge bends clockwise', () {
      final pts = bulgeSegment(CadVec3.zero, const CadVec3(2, 0), -1);
      expect(pts.last, near(const CadVec3(2, 0)));
      // Clockwise from (0,0) to (2,0) passes above the chord.
      expect(pts.map((p) => p.y).reduce(math.max), closeTo(1, 1e-9));
      final ccw = bulgeSegment(CadVec3.zero, const CadVec3(2, 0), 1);
      expect(ccw.map((p) => p.y).reduce(math.min), closeTo(-1, 1e-9));
    });

    test('keeps the start z', () {
      final pts = bulgeSegment(
        const CadVec3(0, 0, 5),
        const CadVec3(1, 1, 9),
        0.3,
      );
      expect(pts.every((p) => p.z == 5), isTrue);
    });
  });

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

  group('CadMatrix', () {
    test('translation, scale and rotation compose', () {
      final m =
          CadMatrix.translation(1, 2, 3) *
          CadMatrix.rotationZ(math.pi / 2) *
          CadMatrix.scale(2, 3, 4);
      expect(m.map(const CadVec3(1, 1, 1)), near(const CadVec3(-2, 4, 7)));
      expect(m.mapX(1, 1, 1), closeTo(-2, 1e-9));
      expect(m.mapY(1, 1, 1), closeTo(4, 1e-9));
      expect(m.mapVector(const CadVec3(1, 0, 0)), near(const CadVec3(0, 2, 0)));
      expect(m.planarScale, closeTo(math.sqrt(6), 1e-9));
      expect(m.mirrors, isFalse);
      expect(CadMatrix.scale(-1, 1).mirrors, isTrue);
      expect(CadMatrix.identity.isIdentity, isTrue);
      expect(CadMatrix.translation(0, 0).isIdentity, isFalse);
    });

    test('OCS of +Z is identity', () {
      expect(identical(CadMatrix.ocs(CadVec3.unitZ), CadMatrix.identity), true);
    });

    test('OCS uses world Y near the poles and world Z elsewhere', () {
      // Near-Z normal: Ax = Wy x N.
      final m = CadMatrix.ocs(const CadVec3(0, 0, -1));
      expect(m.map(const CadVec3(1, 0)), near(const CadVec3(-1, 0)));
      // A horizontal normal: Ax = Wz x N.
      final x = CadMatrix.ocs(const CadVec3(1, 0, 0));
      expect(x.map(const CadVec3(1, 0)), near(const CadVec3(0, 1, 0)));
      expect(x.map(const CadVec3(0, 1)), near(const CadVec3(0, 0, 1)));
      expect(x.map(const CadVec3(0, 0, 1)), near(const CadVec3(1, 0, 0)));
    });
  });

  group('text codes', () {
    test('plainText', () {
      expect(plainText('no codes'), 'no codes');
      expect(plainText('45%%D'), '45°');
      expect(plainText('%%p0.5'), '±0.5');
      expect(plainText('%%c20'), '⌀20');
      expect(plainText('100%%%'), '100%');
      expect(
        plainText('%%uunder%%u %%oover%%O %%kstrike'),
        'under over strike',
      );
      expect(plainText('%%065%%066'), 'AB');
      expect(plainText('50%%x'), '50%%x');
      expect(plainText('end%%'), 'end%%');
    });

    test('plainMText', () {
      expect(plainMText(r'a\Pb\Nc'), 'a\nb\nc');
      expect(plainMText(r'a\~b'), 'a\u00a0b'); // non-breaking space
      expect(plainMText(r'\\ \{ \}'), r'\ { }');
      expect(plainMText(r'\Lu\l\Oo\o\Kk\k'), 'uok');
      expect(plainMText(r'\S1/2;'), '1/2');
      expect(plainMText(r'\S1^2;x'), '1/2x');
      expect(plainMText(r'\S3#4'), '3/4');
      expect(
        plainMText(
          r'{\fArial|b0;\H2.5x;\W0.8;\Q10;\T1.1;\A1;\C1;\c255;\pxqc;A}'
          r'\Fsimplex;B',
        ),
        'AB',
      );
      expect(plainMText(r'\fArial'), '');
      expect(plainMText(r'\X'), 'X');
      expect(plainMText(r'trailing\'), r'trailing\');
      expect(plainMText(r'%%d\P'), '°\n');
    });
  });

  group('display list', () {
    CadStroke stroke(String layer, List<double> xy) =>
        CadStroke(layer, 0, Float64List.fromList(xy));

    test('primitive bounds', () {
      final s = stroke('A', [0, 0, 3, 4]);
      expect(s.length, 2);
      expect(s.bounds.maxY, 4);
      final seg = CadSegments('A', 0, Float64List.fromList([1, 1, 2, 2]));
      expect(seg.bounds.minX, 1);
      expect(seg.lineweight, 0);
      final fill = CadFill('A', 0, [
        Float64List.fromList([0, 0, 1, 0, 1, 1]),
        Float64List.fromList([5, 5, 6, 6]),
      ]);
      expect(fill.bounds.maxX, 6);
      final clip = CadClipGroup('V', Float64List.fromList([0, 0, 9, 9]), [s]);
      expect(clip.bounds.maxX, 9);
      expect(clip.color, 0);
    });

    test('text bounds for every anchor and wrapping', () {
      CadTextRun run(
        CadTextAnchorX ax,
        CadTextAnchorY ay, {
        double wrap = 0,
        double fit = 0,
      }) => CadTextRun(
        '0',
        0,
        text: 'AB\nC',
        x: 0,
        y: 0,
        height: 1,
        anchorX: ax,
        anchorY: ay,
        wrapWidth: wrap,
        fitWidth: fit,
      );
      final h = 2 * 1.67;
      final c = run(CadTextAnchorX.center, CadTextAnchorY.middle).bounds;
      expect(c.minX, closeTo(-0.7, 1e-9));
      expect(c.maxY, closeTo(h / 2, 1e-9));
      final b = run(CadTextAnchorX.left, CadTextAnchorY.bottom).bounds;
      expect(b.minY, 0);
      expect(b.maxY, closeTo(h, 1e-9));
      final t = run(CadTextAnchorX.right, CadTextAnchorY.top).bounds;
      expect(t.maxY, 0);
      expect(t.minY, closeTo(-h, 1e-9));
      final w = run(
        CadTextAnchorX.left,
        CadTextAnchorY.baseline,
        wrap: 50,
      ).bounds;
      expect(w.maxX, 50);
      expect(w.maxY, closeTo(1.2, 1e-9));
      final f = run(
        CadTextAnchorX.left,
        CadTextAnchorY.baseline,
        fit: 9,
      ).bounds;
      expect(f.maxX, 9);
    });

    test('boundsWhere filters by layer', () {
      final dl = CadDisplayList(
        [
          stroke('A', [0, 0, 1, 1]),
          stroke('B', [5, 5, 6, 6]),
        ],
        layers: ['A', 'B'],
        unitsPerMm: 2,
      );
      expect(dl.unitsPerMm, 2);
      expect(identical(dl.boundsWhere(null), dl.bounds), isTrue);
      expect(dl.boundsWhere((l) => l == 'B').minX, 5);
    });

    test('robustBounds drops far outliers', () {
      final prims = <CadPrimitive>[
        for (var i = 0; i < 100; i++)
          stroke('A', [i.toDouble(), i.toDouble(), i + 0.5, i + 1]),
        stroke('A', [1e6, 1e6, 1e6 + 1, 1e6 + 1]),
        // Empty primitives are skipped.
        stroke('A', []),
      ];
      final dl = CadDisplayList(prims, layers: ['A']);
      expect(dl.bounds.maxX, 1e6 + 1);
      final r = dl.robustBounds();
      expect(r.maxX, closeTo(99.5, 1e-9));
      expect(r.minX, 0);
      expect(r.maxY, 100);
      // Filtering by layer goes through the same path.
      expect(dl.robustBounds(include: (l) => l == 'A').maxX, lessThan(200));
      // Only empty primitives: falls back to plain bounds.
      final empty = CadDisplayList(
        [for (var i = 0; i < 60; i++) stroke('A', [])],
        layers: ['A'],
      );
      expect(empty.robustBounds().isEmpty, isTrue);
    });
  });

  group('snap index', () {
    test('toString and empty index', () {
      expect(
        const CadSnapPoint(1, 2, 'L').toString(),
        'CadSnapPoint(1.0, 2.0, L)',
      );
      final idx = CadSnapIndex(CadDisplayList([], layers: []));
      expect(idx.length, 0);
      expect(idx.nearest(0, 0, 10), isNull);
    });

    test('text insertion points are indexed, fills and NaNs are not', () {
      final idx = CadSnapIndex(
        CadDisplayList(
          [
            CadTextRun('T', 0, text: 'x', x: 3, y: 4, height: 1),
            CadFill('F', 0, [
              Float64List.fromList([0, 0, 1, 0, 1, 1]),
            ]),
            CadStroke('S', 0, Float64List.fromList([double.nan, 0, 10, 10])),
          ],
          layers: ['T', 'F', 'S'],
        ),
      );
      expect(idx.length, 2);
      expect(idx.nearest(3.1, 4.1, 1)!.layer, 'T');
    });
  });
}
