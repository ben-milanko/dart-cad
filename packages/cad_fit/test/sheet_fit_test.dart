import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_fit/cad_fit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

import 'scanner.dart';

/// How far [fit] is from [part] at most, both ways, where each is within
/// [reach] of the other. The ends of tiny details can be further off.
void near(SheetFit fit, SheetMetalPart part, double most, {Frame3? place}) {
  final true_ = part.mesh(tolerance: 0.02);
  final found = fit.part.mesh(tolerance: 0.02);
  final at = place ?? someplace;
  Float64List corners(TriMesh m, Frame3 f) => Float64List.fromList([
    for (var i = 0; i < m.triangleCount; i++)
      for (final p in [
        m.triangle(i).$1,
        m.triangle(i).$2,
        m.triangle(i).$3,
      ].map(f.movePoint)) ...[p.x, p.y, p.z],
  ]);
  Float32List spread(TriMesh m, Frame3 f) {
    final out = <double>[];
    final random = math.Random(9);
    for (var i = 0; i < m.triangleCount; i++) {
      final (a, b, c) = m.triangle(i);
      final n = 2 + (b - a).cross(c - a).length ~/ 4;
      for (var k = 0; k < n; k++) {
        var r = random.nextDouble(), s = random.nextDouble();
        if (r + s > 1) (r, s) = (1 - r, 1 - s);
        final p = f.movePoint(a + (b - a) * r + (c - a) * s);
        out.addAll([p.x, p.y, p.z]);
      }
    }
    return Float32List.fromList(out);
  }

  for (final d in [
    deviationOf(spread(found, fit.frame), corners(true_, at), limit: 5),
    deviationOf(spread(true_, at), corners(found, fit.frame), limit: 5),
  ]) {
    expect(d.beyond, lessThan(0.001));
    expect(d.within(0.97), lessThan(most));
  }
}

const _rounded = SheetFitOptions(roundTo: 0.5);

void main() {
  test('a part scanned from all round', () {
    final fit = fitSheetMetal(scanOf(bracket(), spacing: 0.7), _rounded);
    final part = fit.part;
    expect(part.thickness, 2);
    expect(fit.thickness, closeTo(2, 0.05));
    expect(part.radius, closeTo(2, 0.01));
    expect(fit.sideKnown, isTrue);
    expect(fit.leftOut, 0);
    expect(fit.bends, hasLength(2));
    for (final b in fit.bends) {
      expect(b.angle, closeTo(math.pi / 2, 1e-9));
      expect(b.measuredAngle, closeTo(math.pi / 2, 0.01));
      expect(b.measuredRadius, closeTo(2, 0.2));
      expect(b.radius, 2);
    }
    expect(part.flanges, hasLength(2));
    final lengths = [for (final f in part.flanges) f.withLength(0).down];
    expect(lengths.toSet(), {true, false});
    near(fit, bracket(), 0.25);
    expect(fit.deviation.within(0.5), lessThan(0.06));
    expect(fit.deviation.beyond, lessThan(0.001));
  });

  test('a surface of triangles, with the sizes it was made with', () {
    final fit = fitSheetMetal(
      scanOf(bracket(), mesh: true, noise: 0.03, spacing: 0.8),
      _rounded,
    );
    near(fit, bracket(), 0.1);
    final holes = [
      ...fit.part.holes,
      for (final f in fit.part.flanges) ...f.holes,
    ];
    expect(
      [
        for (final h in holes)
          if (h.length == 2) (h[0].x - h[1].x).abs(),
      ]..sort(),
      [closeTo(6.5, 1e-6), closeTo(9, 1e-6), closeTo(10, 1e-6)],
    );
  });

  test('only one side scanned, with one bend on the next', () {
    final fit = fitSheetMetal(scanOf(offset(), from: fromAbove));
    expect(fit.part.thickness, 3);
    expect(fit.part.flanges.single.flanges, hasLength(1));
    expect(fit.part.flanges.single.angle, closeTo(math.pi / 4, 1e-9));
    near(fit, offset(), 0.2);
  });

  test('a tray, and a part with pieces missing', () {
    near(
      fitSheetMetal(scanOf(tray(), from: fromAbove, spacing: 0.7), _rounded),
      tray(),
      0.3,
    );
    final torn = fitSheetMetal(
      scanOf(offset(), from: allRound, gaps: 5, strays: 0.01),
      _rounded,
    );
    expect(torn.deviation.beyond, greaterThan(0.001));
    near(torn, offset(), 0.3);
  });

  test('flat sheet', () {
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, 80, 50),
      thickness: 1,
      radius: 1,
      rule: const KFactorRule(0.4),
      holes: [circleLoop(20, 25, 6)],
    );
    final fit = fitSheetMetal(scanOf(part), _rounded);
    expect(fit.bends, isEmpty);
    expect(fit.part.flanges, isEmpty);
    near(fit, part, 0.15);
  });

  test('without edges or backs the thickness has to be given', () {
    // The top of a bent sheet, as from straight above.
    final random = math.Random(3);
    final points = <double>[];
    for (var i = 0; i < 20000; i++) {
      final x = random.nextDouble() * 60, y = random.nextDouble() * 40;
      points.addAll([x, y, 0]);
      points.addAll([62, y, 2 + random.nextDouble() * 30]);
    }
    for (var i = 0; i < 1500; i++) {
      final a = random.nextDouble() * math.pi / 2;
      points.addAll([
        60 + 2 * math.sin(a),
        random.nextDouble() * 40,
        2 - 2 * math.cos(a),
      ]);
    }
    final scan = CadScan(points: Float32List.fromList(points));
    expect(
      () => fitSheetMetal(scan),
      throwsA(
        isA<SheetFitException>().having(
          (e) => e.problem,
          'problem',
          SheetFitProblem.thicknessUnknown,
        ),
      ),
    );
    final fit = fitSheetMetal(scan, const SheetFitOptions(thickness: 1.5));
    expect(fit.sideKnown, isFalse);
    expect(fit.thickness, isNull);
    expect(fit.part.flanges, hasLength(1));
    final other = fitSheetMetal(
      scan,
      const SheetFitOptions(thickness: 1.5, otherSide: true),
    );
    // Seen from the other side it is the outside of the bend.
    final radii = {
      fit.part.flanges.single.radius!.toStringAsFixed(1),
      other.part.flanges.single.radius!.toStringAsFixed(1),
    };
    expect(radii, {'2.0', '0.5'});
  });

  test('what has no sheet in it', () {
    SheetFitProblem? problem(CadScan scan) {
      try {
        fitSheetMetal(scan);
      } on SheetFitException catch (e) {
        expect('$e', contains(e.problem.name));
        return e.problem;
      }
      return null;
    }

    expect(problem(CadScan(points: Float32List(30))), SheetFitProblem.tooFew);
    final random = math.Random(1);
    expect(
      problem(
        CadScan(
          points: Float32List.fromList([
            for (var i = 0; i < 3000; i++) random.nextDouble() * 100,
          ]),
        ),
      ),
      isNotNull,
    );
  });
}
